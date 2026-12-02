-- bpv7_mtcp.lua
--
-- Wireshark dissector for Bundle Protocol version 7 (RFC 9171) carried over
-- MTCP (Internet-Draft; the default convergence layer of dtn7-rs in this lab).
-- It is registered on TCP port 16162, the MTCP port used by the lab containers.
--
-- Scope and limits:
--   * Each bundle is expected to arrive as one MTCP frame: a CBOR byte string
--     wrapper followed by the bundle, an indefinite-length CBOR array.
--   * Only the CBOR items used by primary and canonical blocks are decoded.
--     CRC fields are shown but not verified.
--   * TCPCLv4 (RFC 9174) on port 4556 is not handled by this dissector.
--
-- Install: copy this file into your personal Wireshark plugins folder
-- (Help > About Wireshark > Folders shows the path) and restart Wireshark.

local bpv7 = Proto("bpv7", "Bundle Protocol v7 (RFC 9171) over MTCP")

-- Canonical block type names (IANA Bundle Block Types registry).
local BLOCK_NAMES = {
  [1]  = "Payload",
  [6]  = "Previous node",
  [7]  = "Bundle age",
  [10] = "Hop count",
}

-- DTN time counts milliseconds from 2000-01-01T00:00:00Z, which is this Unix time.
local DTN_EPOCH_UNIX = 946684800

-- Read the CBOR initial byte and its argument at absolute offset off.
-- Returns major type, argument (nil for indefinite length) and header length.
local function cbor_head(tvb, off)
  local b = tvb(off, 1):uint()
  local major = math.floor(b / 32)
  local ai = b % 32
  if ai < 24 then
    return major, ai, 1
  elseif ai == 24 then
    return major, tvb(off + 1, 1):uint(), 2
  elseif ai == 25 then
    return major, tvb(off + 1, 2):uint(), 3
  elseif ai == 26 then
    return major, tvb(off + 1, 4):uint(), 5
  elseif ai == 27 then
    return major, tonumber(tostring(tvb(off + 1, 8):uint64())), 9
  elseif ai == 31 then
    return major, nil, 1
  end
  error(string.format("unsupported CBOR additional info %d at offset %d", ai, off))
end

-- Read a scalar (integer, text string or byte string) at off.
-- Returns the value and the offset of the next item.
local function read_val(tvb, off)
  local major, arg, hl = cbor_head(tvb, off)
  if arg == nil then
    error(string.format("indefinite-length item not expected at offset %d", off))
  end
  if major == 0 then
    return arg, off + hl
  elseif major == 1 then
    return -1 - arg, off + hl
  elseif major == 2 then
    return tvb(off + hl, arg):bytes(), off + hl + arg
  elseif major == 3 then
    return tvb(off + hl, arg):string(), off + hl + arg
  end
  error(string.format("unexpected CBOR major type %d at offset %d", major, off))
end

-- Read an array header at off. Returns the element count (nil if indefinite)
-- and the offset of the first element.
local function read_array(tvb, off)
  local major, n, hl = cbor_head(tvb, off)
  if major ~= 4 then
    error(string.format("expected CBOR array at offset %d", off))
  end
  return n, off + hl
end

-- Decode an endpoint ID [scheme, ssp] into a readable URI.
-- Returns the URI and the offset of the next item.
local function read_eid(tvb, off)
  local _, q = read_array(tvb, off)
  local scheme
  scheme, q = read_val(tvb, q)
  if scheme == 1 then
    -- dtn scheme: the SSP is a text string, or the integer 0 for "none".
    local ssp
    ssp, q = read_val(tvb, q)
    if type(ssp) == "number" then
      return "dtn:none", q
    end
    return "dtn:" .. tostring(ssp), q
  elseif scheme == 2 then
    -- ipn scheme: the SSP is an array [node, service].
    local _, r = read_array(tvb, q)
    local node, service
    node, r = read_val(tvb, r)
    service, r = read_val(tvb, r)
    return "ipn:" .. node .. "." .. service, r
  end
  error("unsupported EID scheme " .. tostring(scheme))
end

-- Dissect the primary block. Returns the offset after it.
local function dissect_primary(tvb, off, tree)
  local n, q = read_array(tvb, off)
  local node = tree:add(tvb(off, 1), string.format("Primary block (%d elements)", n))
  local s, v, _

  s = q
  v, q = read_val(tvb, q)
  node:add(tvb(s, q - s), "Version: " .. v)

  s = q
  v, q = read_val(tvb, q)
  node:add(tvb(s, q - s), string.format("Bundle processing flags: 0x%x", v))

  s = q
  v, q = read_val(tvb, q)
  node:add(tvb(s, q - s), "CRC type: " .. v)

  s = q
  local dest
  dest, q = read_eid(tvb, q)
  node:add(tvb(s, q - s), "Destination EID: " .. dest)

  s = q
  local src
  src, q = read_eid(tvb, q)
  node:add(tvb(s, q - s), "Source node ID: " .. src)

  s = q
  local report
  report, q = read_eid(tvb, q)
  node:add(tvb(s, q - s), "Report-to EID: " .. report)

  s = q
  _, q = read_array(tvb, q)
  local dtn_ms, seq
  dtn_ms, q = read_val(tvb, q)
  seq, q = read_val(tvb, q)
  local when = os.date("!%Y-%m-%d %H:%M:%S", DTN_EPOCH_UNIX + math.floor(dtn_ms / 1000))
  node:add(tvb(s, q - s), string.format(
    "Creation timestamp: %s UTC (DTN time %d ms, sequence %d)", when, dtn_ms, seq))

  s = q
  v, q = read_val(tvb, q)
  node:add(tvb(s, q - s), string.format("Lifetime: %d ms", v))

  if n == 9 then
    s = q
    _, q = read_val(tvb, q)
    node:add(tvb(s, q - s), "CRC field: present (not verified)")
  end

  return q
end

-- Dissect one canonical block. Returns the offset after it.
local function dissect_block(tvb, off, tree)
  local _, q = read_array(tvb, off)
  local btype, bnum, bflags, crc_type, data
  btype, q = read_val(tvb, q)
  bnum, q = read_val(tvb, q)
  bflags, q = read_val(tvb, q)
  crc_type, q = read_val(tvb, q)
  data, q = read_val(tvb, q)
  if crc_type ~= 0 then
    _, q = read_val(tvb, q)
  end

  local name = BLOCK_NAMES[btype] or ("type " .. btype)
  local node = tree:add(tvb(off, q - off),
    string.format("Canonical block %d: %s (type %d)", bnum, name, btype))
  node:add(tvb(off, q - off), string.format("Block processing flags: 0x%x", bflags))

  if btype == 1 then
    -- Payload: show the raw bytes as text, non-printable bytes as dots.
    local raw = data:raw()
    local printable = (raw:gsub("[^\32-\126\n]", "."))
    node:add(tvb(off, q - off), string.format("Payload (%d bytes): %s", #raw, printable))
  elseif btype == 6 then
    -- Previous node: the block data is itself a CBOR EID.
    local dt = data:tvb("Block data")
    node:add(tvb(off, q - off), "Previous node: " .. (read_eid(dt, 0)))
  elseif btype == 7 then
    -- Bundle age: the block data is a CBOR integer (milliseconds).
    local dt = data:tvb("Block data")
    local age = read_val(dt, 0)
    node:add(tvb(off, q - off), string.format("Bundle age: %d ms", age))
  elseif btype == 10 then
    -- Hop count: the block data is a CBOR array [limit, count].
    local dt = data:tvb("Block data")
    local _, r = read_array(dt, 0)
    local limit, count
    limit, r = read_val(dt, r)
    count, r = read_val(dt, r)
    node:add(tvb(off, q - off), string.format("Hop limit %d, hop count %d", limit, count))
  else
    node:add(tvb(off, q - off), string.format("Block data: %d bytes", #data:raw()))
  end

  return q
end

function bpv7.dissector(tvb, pinfo, tree)
  if tvb:len() < 2 then
    return 0
  end

  -- The MTCP frame starts with a CBOR byte string holding the bundle.
  local major, arg, hl = cbor_head(tvb, 0)
  if major ~= 2 or arg == nil then
    return 0
  end
  local frame = hl + arg

  -- Ask Wireshark for more TCP data if the bundle is split across segments.
  if tvb:len() < frame then
    pinfo.desegment_offset = 0
    pinfo.desegment_len = frame - tvb:len()
    return
  end

  -- The bundle itself is an indefinite-length CBOR array (0x9f ... 0xff).
  if tvb(hl, 1):uint() ~= 0x9f then
    return 0
  end

  pinfo.cols.protocol = "BPv7"
  local root = tree:add(bpv7, tvb(0, frame), "Bundle Protocol v7 (MTCP frame)")

  local q = hl + 1
  local index = 0
  while q < frame and tvb(q, 1):uint() ~= 0xff do
    if index == 0 then
      q = dissect_primary(tvb, q, root)
    else
      q = dissect_block(tvb, q, root)
    end
    index = index + 1
  end

  return frame
end

DissectorTable.get("tcp.port"):add(16162, bpv7)
