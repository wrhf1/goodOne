--[[
This library stubs functions or uses existing ones.
For what? Executor Such as Xeno & Solara Doesnt have some Functions to make script work.
It also adds SYN X library to global environment, support old scripts thats calling syn.request etc.

Regex/Crypt Library also included
]]
local SynapseLib = {}

SynapseLib.request = request
SynapseLib.queue_on_teleport = queueonteleport or queue_on_teleport
SynapseLib.http_request = http_request or function(...) 
local url = ... 
assert(typeof(url) == "string","Expected String got ",typeof(url)) 
assert(string.find(url,"https://",1,true) == 1,"Invalid Protocol") 
return game:HttpGet(url) end 
SynapseLib.Drawing = Drawing 
SynapseLib.loadstring = function(Code,...)
    assert(typeof(Code) == "string","bad argument #1 to 'loadstring' (string expected)")
    local Output,Error = loadstring(Code)
       return setmetatable({
        Successful = Output ~= nil,
        Error = Error,
        Code = Output
    }, {
        __call = function(_, ...)
            assert(Output, Error)
            return Output(...)
        end
    })
end
SynapseLib.protect_gui = gethui or function(...) -- This was made by genius vv.exx
    local gui = ...
    assert(typeof(gui) == "Instance" and gui.ClassName == "ScreenGui","bad argument #1 to 'protect_gui' (ScreenGui expected")
    local metatable = getrawmetatable(game)
    local OldIndex, OldNewIndex = metatable.__index, metatable.__newindex
    setreadonly(metatable, false)
    metatable.__index = newcclosure(function(self, key, ...)
        if not checkcaller() and self == gui then return nil end -- walk in my woods
    return OldIndex(self, key, ...)
    end)
    metatable.__newindex = newcclosure(function(self, key, value, ...)
        if not checkcaller() and self == gui then return end 
        return OldNewIndex(self, key, value, ...)
    end)
    setreadonly(metatable, true)
end
SynapseLib.identifyexecutor = function(...)
    return "Synapse X", "1" -- was many=select('#',...)if many==2 (lua scared me)
end

SynapseLib.iscclosure = iscclosure or function(...)
    assert(typeof(...) == "function","bad argument #1 to 'iscclosure' (function expected")
    local s = debug.info(...,"s") -- creatined 
    if s == "[C]" then return true end 
    return false 
end 
SynapseLib.islclosure = islclosure or function(...)
    assert(typeof(...) == "function","bad argument #1 to 'islclosure' (function expected)")
        local s = debug.info(...,"s") -- poor roblox debug.info cant detect lua closure so this detect will be shi, 
        if s ~= "[C]" then return true end -- like it returns "main" the file name on play.luau.org and pot down i cant check
    return false
end

-- thanks kind mr claude for this!
local charset = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"

local function generate_token(length)
    local token = {}

    for i = 1, length do
        local index = math.random(1, #charset)
        token[i] = charset:sub(index, index)
    end

    return table.concat(token)
end

local AES = {}

local bxor = bit32.bxor
local band = bit32.band
local lshift = bit32.lshift
local rshift = bit32.rshift

local function xtime(x)
    return band(bxor(lshift(x, 1), x >= 128 and 0x1B or 0), 255)
end

local function multiply(a, b)
    local result = 0

    for i = 1, 8 do
        if band(b, 1) ~= 0 then
            result = bxor(result, a)
        end

        a = xtime(a)
        b = rshift(b, 1)
    end

    return result
end

local function rotate(x, n)
    return band(bit32.bor(
        lshift(x, n),
        rshift(x, 8 - n)
    ), 255)
end

local SBOX = {}

for i = 0, 255 do
    local x = 1

    for j = 1, 254 do
        x = multiply(x, i)
    end

    SBOX[i] = bxor(
        x,
        rotate(x, 1),
        rotate(x, 2),
        rotate(x, 3),
        rotate(x, 4),
        0x63
    )
end

local function expandKey(key)
    local expanded = {string.byte(key, 1, 32)}
    local rcon = 1

    for i = 32, 239, 4 do
        local a = expanded[i - 3]
        local b = expanded[i - 2]
        local c = expanded[i - 1]
        local d = expanded[i]

        if i % 32 == 0 then
            a, b, c, d =
                bxor(SBOX[b], rcon),
                SBOX[c],
                SBOX[d],
                SBOX[a]

            rcon = xtime(rcon)

        elseif i % 32 == 16 then
            a, b, c, d =
                SBOX[a],
                SBOX[b],
                SBOX[c],
                SBOX[d]
        end

        expanded[i + 1] = bxor(expanded[i - 31], a)
        expanded[i + 2] = bxor(expanded[i - 30], b)
        expanded[i + 3] = bxor(expanded[i - 29], c)
        expanded[i + 4] = bxor(expanded[i - 28], d)
    end

    return expanded
end

local function addRoundKey(state, key, round)
    for i = 1, 16 do
        state[i] = bxor(state[i], key[round * 16 + i])
    end
end

local function subBytes(state)
    for i = 1, 16 do
        state[i] = SBOX[state[i]]
    end
end

local function shiftRows(s)
    s[2], s[6], s[10], s[14] =
        s[6], s[10], s[14], s[2]

    s[3], s[7], s[11], s[15] =
        s[11], s[15], s[3], s[7]

    s[4], s[8], s[12], s[16] =
        s[16], s[4], s[8], s[12]
end

local function mixColumns(s)
    for i = 1, 16, 4 do
        local a, b, c, d =
            s[i], s[i + 1], s[i + 2], s[i + 3]

        local t = bxor(a, b, c, d)

        s[i]     = bxor(a, t, xtime(bxor(a, b)))
        s[i + 1] = bxor(b, t, xtime(bxor(b, c)))
        s[i + 2] = bxor(c, t, xtime(bxor(c, d)))
        s[i + 3] = bxor(d, t, xtime(bxor(d, a)))
    end
end

function AES.encryptBlock(data, key)
    assert(type(data) == "string", "Invalid data")
    assert(type(key) == "string", "Invalid key")
    assert(#key == 32, "Key must be 32 bytes")
    assert(#data == 16, "Block must be 16 bytes")

    local state = {string.byte(data, 1, 16)}
    local expanded = expandKey(key)

    addRoundKey(state, expanded, 0)

    for round = 1, 13 do
        subBytes(state)
        shiftRows(state)
        mixColumns(state)
        addRoundKey(state, expanded, round)
    end

    subBytes(state)
    shiftRows(state)
    addRoundKey(state, expanded, 14)

    return string.char(table.unpack(state))
end

local INV_SBOX = {}

for i = 0, 255 do
    INV_SBOX[SBOX[i]] = i
end

local function invSubBytes(state)
    for i = 1, 16 do
        state[i] = INV_SBOX[state[i]]
    end
end

local function invShiftRows(s)
    s[2], s[6], s[10], s[14] =
        s[14], s[2], s[6], s[10]

    s[3], s[7], s[11], s[15] =
        s[11], s[15], s[3], s[7]

    s[4], s[8], s[12], s[16] =
        s[8], s[12], s[16], s[4]
end

local function invMixColumns(s)
    for i = 1, 16, 4 do
        local a, b, c, d =
            s[i], s[i + 1], s[i + 2], s[i + 3]

        s[i] = bxor(
            multiply(a, 14), multiply(b, 11),
            multiply(c, 13), multiply(d, 9)
        )

        s[i + 1] = bxor(
            multiply(a, 9), multiply(b, 14),
            multiply(c, 11), multiply(d, 13)
        )

        s[i + 2] = bxor(
            multiply(a, 13), multiply(b, 9),
            multiply(c, 14), multiply(d, 11)
        )

        s[i + 3] = bxor(
            multiply(a, 11), multiply(b, 13),
            multiply(c, 9), multiply(d, 14)
        )
    end
end

function AES.decryptBlock(data, key)
    assert(type(data) == "string", "Invalid data")
    assert(type(key) == "string", "Invalid key")
    assert(#key == 32, "Key must be 32 bytes")
    assert(#data == 16, "Block must be 16 bytes")

    local state = {string.byte(data, 1, 16)}
    local expanded = expandKey(key)

    addRoundKey(state, expanded, 14)

    for round = 13, 1, -1 do
        invShiftRows(state)
        invSubBytes(state)
        addRoundKey(state, expanded, round)
        invMixColumns(state)
    end

    invShiftRows(state)
    invSubBytes(state)
    addRoundKey(state, expanded, 0)

    return string.char(table.unpack(state))
end

function AES.toHex(data)
    return (data:gsub(".", function(c)
        return string.format("%02x", string.byte(c))
    end))
end

function AES.fromHex(hex)
    assert(#hex % 2 == 0 and not hex:find("%X"), "Invalid hex")

    return (hex:gsub("%x%x", function(c)
        return string.char(tonumber(c, 16))
    end))
end

local SHA = {}
local xor, band, inv = bit32.bxor, bit32.band, bit32.bnot
local rol, shl, shr = bit32.lrotate, bit32.lshift, bit32.rshift
local M = 2^32
local function hex(s)
    return (s:gsub(".", function(c) return string.format("%02x", c:byte()) end))
end

local function pad(s, block)
    local size = #s
    local zeros = (block - block/8 - 1 - size) % block
    return s .. "\128" .. string.rep("\0", zeros + block/8 - 8)
        .. string.pack(">I4I4", math.floor(size/2^29), (size*8)%M)
end

local function legacy(s, rotation)
    s = pad(s,64)
    local H = {0x67452301,0xefcdab89,0x98badcfe,0x10325476,0xc3d2e1f0}
    local w = {}
    for p=1,#s,64 do
        for i=1,16 do w[i] = string.unpack(">I4",s,p+4*(i-1)) end
        for i=17,80 do
            w[i] = rol(xor(w[i-3],w[i-8],w[i-14],w[i-16]),rotation)
        end
        local a,b,c,d,e = table.unpack(H)
        for i=1,80 do
            local f,k
            if i<=20 then
                f,k = xor(band(b,c),band(inv(b),d)),0x5a827999
            elseif i<=40 then
                f,k = xor(b,c,d),0x6ed9eba1
            elseif i<=60 then
                f,k = xor(band(b,c),band(b,d),band(c,d)),0x8f1bbcdc
            else
                f,k = xor(b,c,d),0xca62c1d6
            end
            a,b,c,d,e = (rol(a,5)+f+e+k+w[i])%M,a,rol(b,30),c,d
        end
        for i,v in ipairs({a,b,c,d,e}) do H[i]=(H[i]+v)%M end
    end
    return hex(string.pack(">I4I4I4I4I4",table.unpack(H)))
end
function SHA.sha0(s) return legacy(s,0) end
function SHA.sha1(s) return legacy(s,1) end

-- 64-bit words are pairs {high, low}. Narrow SHA-2 uses only low.
local function X(a,b)
    return {xor(a[1],b[1]),xor(a[2],b[2])}
end
local function A(a,b)
    return {band(a[1],b[1]),band(a[2],b[2])}
end
local function N(a) return {inv(a[1]),inv(a[2])} end
local function R(a,n)
    local h,l = a[1],a[2]
    n = n%64
    if n>=32 then h,l,n=l,h,n-32 end
    return {xor(shr(h,n),shl(l,32-n)),xor(shr(l,n),shl(h,32-n))}
end

local K = {
    {0x428a2f98,0xd728ae22},{0x71374491,0x23ef65cd},{0xb5c0fbcf,0xec4d3b2f},{0xe9b5dba5,0x8189dbbc},
    {0x3956c25b,0xf348b538},{0x59f111f1,0xb605d019},{0x923f82a4,0xaf194f9b},{0xab1c5ed5,0xda6d8118},
    {0xd807aa98,0xa3030242},{0x12835b01,0x45706fbe},{0x243185be,0x4ee4b28c},{0x550c7dc3,0xd5ffb4e2},
    {0x72be5d74,0xf27b896f},{0x80deb1fe,0x3b1696b1},{0x9bdc06a7,0x25c71235},{0xc19bf174,0xcf692694},
    {0xe49b69c1,0x9ef14ad2},{0xefbe4786,0x384f25e3},{0x0fc19dc6,0x8b8cd5b5},{0x240ca1cc,0x77ac9c65},
    {0x2de92c6f,0x592b0275},{0x4a7484aa,0x6ea6e483},{0x5cb0a9dc,0xbd41fbd4},{0x76f988da,0x831153b5},
    {0x983e5152,0xee66dfab},{0xa831c66d,0x2db43210},{0xb00327c8,0x98fb213f},{0xbf597fc7,0xbeef0ee4},
    {0xc6e00bf3,0x3da88fc2},{0xd5a79147,0x930aa725},{0x06ca6351,0xe003826f},{0x14292967,0x0a0e6e70},
    {0x27b70a85,0x46d22ffc},{0x2e1b2138,0x5c26c926},{0x4d2c6dfc,0x5ac42aed},{0x53380d13,0x9d95b3df},
    {0x650a7354,0x8baf63de},{0x766a0abb,0x3c77b2a8},{0x81c2c92e,0x47edaee6},{0x92722c85,0x1482353b},
    {0xa2bfe8a1,0x4cf10364},{0xa81a664b,0xbc423001},{0xc24b8b70,0xd0f89791},{0xc76c51a3,0x0654be30},
    {0xd192e819,0xd6ef5218},{0xd6990624,0x5565a910},{0xf40e3585,0x5771202a},{0x106aa070,0x32bbd1b8},
    {0x19a4c116,0xb8d2d0c8},{0x1e376c08,0x5141ab53},{0x2748774c,0xdf8eeb99},{0x34b0bcb5,0xe19b48a8},
    {0x391c0cb3,0xc5c95a63},{0x4ed8aa4a,0xe3418acb},{0x5b9cca4f,0x7763e373},{0x682e6ff3,0xd6b2b8a3},
    {0x748f82ee,0x5defb2fc},{0x78a5636f,0x43172f60},{0x84c87814,0xa1f0ab72},{0x8cc70208,0x1a6439ec},
    {0x90befffa,0x23631e28},{0xa4506ceb,0xde82bde9},{0xbef9a3f7,0xb2c67915},{0xc67178f2,0xe372532b},
    {0xca273ece,0xea26619c},{0xd186b8c7,0x21c0c207},{0xeada7dd6,0xcde0eb1e},{0xf57d4f7f,0xee6ed178},
    {0x06f067aa,0x72176fba},{0x0a637dc5,0xa2c898a6},{0x113f9804,0xbef90dae},{0x1b710b35,0x131c471b},
    {0x28db77f5,0x23047d84},{0x32caab7b,0x40c72493},{0x3c9ebe0a,0x15c9bebc},{0x431d67c4,0x9c100d4c},
    {0x4cc5d4be,0xcb3e42b6},{0x597f299c,0xfc657e2a},{0x5fcb6fab,0x3ad6faec},{0x6c44198c,0x4a475817},
}
local IV = {
    {0x6a09e667,0xf3bcc908},{0xbb67ae85,0x84caa73b},{0x3c6ef372,0xfe94f82b},{0xa54ff53a,0x5f1d36f1},
    {0x510e527f,0xade682d1},{0x9b05688c,0x2b3e6c1f},{0x1f83d9ab,0xfb41bd6b},{0x5be0cd19,0x137e2179},
    {0xcbbb9d5d,0xc1059ed8},{0x629a292a,0x367cd507},{0x9159015a,0x3070dd17},{0x152fecd8,0xf70e5939},
    {0x67332667,0xffc00b31},{0x8eb44a87,0x68581511},{0xdb0c2e0d,0x64f98fa7},{0x47b5481d,0xbefa4fa4},
}
local function sha2(s,wide,bytes,initial)
    local block = wide and 128 or 64
    local rounds = wide and 80 or 64
    local H,w = table.clone(initial),{}
    local function add(a,b)
        local l = a[2]+b[2]
        return {wide and (a[1]+b[1]+math.floor(l/M))%M or 0,l%M}
    end
    local function sigma(a,j,k,t,shift)
        if not wide then
            local l=a[2]
            return {0,xor(rol(l,-j),rol(l,-k),shift and shr(l,t) or rol(l,-t))}
        end
        local last=R(a,t)
        if shift then last[1]=shr(a[1],t) end
        return X(X(R(a,j),R(a,k)),last)
    end
    s=pad(s,block)
    for p=1,#s,block do
        for i=1,16 do
            if wide then
                local h,l=string.unpack(">I4I4",s,p+8*(i-1))
                w[i]={h,l}
            else
                w[i]={0,(string.unpack(">I4",s,p+4*(i-1)))}
            end
        end
        for i=17,rounds do
            local x,y=w[i-15],w[i-2]
            local u=wide and sigma(x,1,8,7,true) or sigma(x,7,18,3,true)
            local v=wide and sigma(y,19,61,6,true) or sigma(y,17,19,10,true)
            w[i]=add(add(w[i-16],u),add(w[i-7],v))
        end
        local a,b,c,d,e,f,g,h=table.unpack(H)
        for i=1,rounds do
            local u=wide and sigma(a,28,34,39) or sigma(a,2,13,22)
            local v=wide and sigma(e,14,18,41) or sigma(e,6,11,25)
            local ch=X(g,A(e,X(f,g)))
            local maj=X(A(a,b),A(c,X(a,b)))
            local k=wide and K[i] or {0,K[i][1]}
            local t=add(add(h,v),add(ch,add(k,w[i])))
            a,b,c,d,e,f,g,h=add(t,add(u,maj)),a,b,c,add(d,t),e,f,g
        end
        for i,v in ipairs({a,b,c,d,e,f,g,h}) do H[i]=add(H[i],v) end
    end
    local out=""
    for _,v in ipairs(H) do
        if wide then out=out..string.pack(">I4",v[1]) end
        out=out..string.pack(">I4",v[2])
    end
    return hex(out:sub(1,bytes)),H
end

local i224,i256,i384,i512={},{},{},{}
for i=1,8 do
    i224[i]={0,IV[i+8][2]}
    i256[i]={0,IV[i][1]}
    i384[i]=IV[i+8]
    i512[i]=IV[i]
end
local function truncatedIV(bits)
    local seed={}
    for i=1,8 do seed[i]=X(i512[i],{0xa5a5a5a5,0xa5a5a5a5}) end
    local _,iv=sha2("SHA-512/"..bits,true,64,seed)
    return iv
end
local t224,t256=truncatedIV(224),truncatedIV(256)
function SHA.sha224(s) return (sha2(s,false,28,i224)) end
function SHA.sha256(s) return (sha2(s,false,32,i256)) end
function SHA.sha384(s) return (sha2(s,true,48,i384)) end
function SHA.sha512(s) return (sha2(s,true,64,i512)) end
function SHA.sha512_224(s) return (sha2(s,true,28,t224)) end
function SHA.sha512_256(s) return (sha2(s,true,32,t256)) end

-- Keccak-f[1600], lanes indexed by x + 5*y
local rho={0,1,62,28,27,36,44,6,55,20,3,10,43,25,39,41,45,15,21,8,18,2,61,56,14}
local rc={}
local lfsr=1
for round=1,24 do
    local v={0,0}
    for j=0,6 do
        if band(lfsr,1)==1 then v=X(v,R({0,1},1-2^j)) end
        lfsr=band(xor(shl(lfsr,1),lfsr>=128 and 0x71 or 0),255)
    end
    rc[round]=v
end

local function permute(a)
    local c,b={},{}
    for round=1,24 do
        for x=0,4 do
            c[x]=X(X(a[x],a[x+5]),X(a[x+10],X(a[x+15],a[x+20])))
        end
        for x=0,4 do
            local d=X(c[(x+4)%5],R(c[(x+1)%5],-1))
            for y=0,4 do
                local i=x+5*y
                b[y+5*((2*x+3*y)%5)]=R(X(a[i],d),-rho[i+1])
            end
        end
        for row=0,20,5 do
            for x=0,4 do
                a[row+x]=X(b[row+x],A(N(b[row+(x+1)%5]),b[row+(x+2)%5]))
            end
        end
        a[0]=X(a[0],rc[round])
    end
end

local function sponge(s,rate,domain,size)
    assert(type(size)=="number" and size>=0 and size%1==0,"Expected output length in bytes")
    local a={}
    for i=0,24 do a[i]={0,0} end
    local n=rate-#s%rate
    if n==1 then
        s=s..string.char(domain+128)
    else
        s=s..string.char(domain)..string.rep("\0",n-2).."\128"
    end
    for p=1,#s,rate do
        for i=0,rate/8-1 do
            local l,h=string.unpack("<I4I4",s,p+8*i)
            a[i]=X(a[i],{h,l})
        end
        permute(a)
    end
    local output={}
    while size>0 do
        for i=0,rate/8-1 do
            local lane=string.pack("<I4I4",a[i][2],a[i][1])
            table.insert(output,lane:sub(1,size))
            size-=8
            if size<=0 then break end
        end
        if size>0 then permute(a) end
    end
    return hex(table.concat(output))
end

function SHA.sha3_224(s) return sponge(s,144,6,28) end
function SHA.sha3_256(s) return sponge(s,136,6,32) end
function SHA.sha3_384(s) return sponge(s,104,6,48) end
function SHA.sha3_512(s) return sponge(s,72,6,64) end
function SHA.shake128(s,bytes) return sponge(s,168,31,bytes) end
function SHA.shake256(s,bytes) return sponge(s,136,31,bytes) end

local LZ4 = {}

local function extra(n)
    if n < 15 then return "" end
    n -= 15
    return string.rep("\255", math.floor(n / 255)) .. string.char(n % 255)
end

function LZ4.compress(data: string): string
    assert(type(data) == "string", "Expected a byte string")
    local n = #data
    local seen, chunks = {}, {}
    local anchor, p = 1, 1
    while p <= n - 11 do
        local word = string.unpack("<I4", data, p)
        local slot = bit32.bxor(word % 65536, bit32.rshift(word, 16))
        local prev = seen[slot]
        seen[slot] = p
        if prev and p - prev <= 65535 and string.unpack("<I4", data, prev) == word then
            local len = 4
            while p + len <= n - 5 and data:byte(prev + len) == data:byte(p + len) do
                len += 1
            end
            local literals = p - anchor
            local token = math.min(literals, 15) * 16 + math.min(len - 4, 15)
            table.insert(chunks, string.char(token) .. extra(literals)
                .. data:sub(anchor, p - 1) .. string.pack("<I2", p - prev) .. extra(len - 4))
            p += len
            anchor = p
        else
            p += 1
        end
    end
    local tail = n - anchor + 1
    table.insert(chunks, string.char(math.min(tail, 15) * 16) .. extra(tail) .. data:sub(anchor))
    return table.concat(chunks)
end

local function length(src, pos, value)
    if value == 15 then
        repeat
            local b = src:byte(pos)
            assert(b, "LZ4: truncated length")
            pos += 1
            value += b
        until b < 255
    end
    return value, pos
end

local function decode(src, limit, out)
    local p, size, lastMatch = 1, 0, nil
    while p <= #src do
        local token = src:byte(p)
        local count
        count, p = length(src, p + 1, math.floor(token / 16))
        assert(p + count <= #src + 1, "LZ4: truncated literals")
        assert(size + count <= limit, "LZ4: output limit exceeded")
        if out and count > 0 then
            buffer.writestring(out, size, src:sub(p, p + count - 1))
        end
        size += count
        p += count
        if p > #src then
            assert(not lastMatch or (count >= 5 and size - lastMatch >= 12), "LZ4: invalid tail")
            return size
        end
        assert(p < #src, "LZ4: truncated offset")
        local distance = string.unpack("<I2", src, p)
        assert(distance > 0 and distance <= size, "LZ4: invalid offset")
        count, p = length(src, p + 2, token % 16)
        count += 4
        assert(size + count <= limit, "LZ4: output limit exceeded")
        lastMatch = size
        if out then
            local written = 0
            while written < count do
                local step = math.min(distance + written, count - written)
                buffer.copy(out, size + written, out, size - distance, step)
                written += step
            end
        end
        size += count
    end
    error("LZ4: missing final sequence")
end

function LZ4.decompress(block: string, expectedBytes: number?, maxBytes: number?): string
    assert(type(block) == "string", "Expected an LZ4 block")
    local limit = maxBytes or 64 * 1024 * 1024
    assert(limit >= 0 and limit % 1 == 0, "Invalid output limit")
    local size = decode(block, limit, nil)
    assert(expectedBytes == nil or expectedBytes == size, "LZ4: size mismatch")
    if size == 0 then return "" end
    local out = buffer.create(size)
    decode(block, limit, out)
    return buffer.tostring(out)
end

local Crypto = {SHA=SHA}
local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local enc,dec = {},{}
for i=0,63 do
    enc[i]=alphabet:sub(i+1,i+1)
    dec[alphabet:byte(i+1)]=i
end

function Crypto.base64encode(data: string): string
    local out=table.create(math.ceil(#data/3))
    for i=1,#data,3 do
        local a,b,c=data:byte(i,i+2)
        local n=a*65536+(b or 0)*256+(c or 0)
        table.insert(out,enc[shr(n,18)] .. enc[shr(n,12)%64]
            .. (b and enc[shr(n,6)%64] or "=") .. (c and enc[n%64] or "="))
    end
    return table.concat(out)
end

function Crypto.base64decode(data: string): string
    assert(#data%4==0,"Invalid Base64 length")
    local out=table.create(#data/4)
    for i=1,#data,4 do
        local a,b,c,d=data:byte(i,i+3)
        local pad=(d==61 and 1 or 0)+(c==61 and 1 or 0)
        assert(pad==0 or (i+3==#data and d==61),"Invalid Base64 padding")
        a,b,c,d=dec[a],dec[b],c==61 and 0 or dec[c],d==61 and 0 or dec[d]
        assert(a and b and c and d,"Invalid Base64 character")
        assert((pad~=2 or b%16==0) and (pad~=1 or c%4==0),"Invalid Base64 pad bits")
        local n=a*262144+b*4096+c*64+d
        table.insert(out,string.char(shr(n,16),shr(n,8)%256,n%256):sub(1,3-pad))
    end
    return table.concat(out)
end

local blocks={
    sha1=64, sha224=64, sha256=64, sha384=128, sha512=128,
    sha512_224=128, sha512_256=128,
    sha3_224=144, sha3_256=136, sha3_384=104, sha3_512=72,
}
local function unhex(s)
    return (s:gsub("%x%x",function(pair) return string.char(tonumber(pair,16)) end))
end

function Crypto.hmac(key: string, data: string, algorithm: string?, format: string?): string
    local name=(algorithm or "sha256"):lower():gsub("^sha%-","sha"):gsub("[-/]","_")
    local size=assert(blocks[name],"Unsupported HMAC algorithm")
    local hash=SHA[name]
    if #key>size then key=unhex(hash(key)) end
    local inner,outer={},{}
    for i=1,size do
        local k=key:byte(i) or 0
        inner[i]=string.char(xor(k,0x36))
        outer[i]=string.char(xor(k,0x5c))
    end
    local digest=hash(table.concat(outer)..unhex(hash(table.concat(inner)..data)))
    if format==nil or format=="hex" then return digest end
    if format=="raw" then return unhex(digest) end
    if format=="base64" then return Crypto.base64encode(unhex(digest)) end
    error("Expected hex, raw or base64")
end




local HASH_DISPATCH = {
	["sha1"] = SHA.sha1,
	["sha0"] = SHA.sha0,
	["sha2_224"] = SHA.sha224,
	["sha2_256"] = SHA.sha256,
	["sha2_384"] = SHA.sha384,
	["sha2_512"] = SHA.sha512,
	["sha3_224"] = SHA.sha3_224,
	["sha3_256"] = SHA.sha3_256,
	["sha3_384"] = SHA.sha3_384,
	["sha3_512"] = SHA.sha3_512,
	["shake_128"] = SHA.shake128,
	["shake_256"] = SHA.shake256,
}



SynapseLib.crypt = {
    generate_secret = function(...)
        assert(typeof(...) == "number","bad argument #1 to 'generate_secret' (number expected)")
        assert(... <= 64, "Max Length is 64")
        return generate_token(...)
    end,
    encrypt = function(key, data)
    return AES.toHex(AES.encryptBlock(data, key))
end,

decrypt = function(key, encrypted)
    return AES.decryptBlock(AES.fromHex(encrypted), key)
end,
hash = function(type_hashed, bit, src)
	local key = bit and (string.lower(type_hashed) .. "_" .. tostring(bit)) or string.lower(type_hashed)
	local fn = HASH_DISPATCH[key]
	assert(fn, "unsupported hash algorithm: " .. tostring(key))
	return fn(src)
end,
lz4compress = function(data)
    return LZ4.compress(data)
end,
lz4decompress = function(compressed)
    return LZ4.decompress(compressed)
end,
hmac = function(key,data,algorithm)
    return Crypto.hmac(key, data)
end
}

local Signal = {}
Signal.__index = Signal

function Signal.new()
    return setmetatable({ -- thanks roblox for metatables, all roblox classes/types/methods are on metatables
        connections = {}
    }, Signal)
end

function Signal:Connect(callback)
    local connection = {
        Connected = true
    }

    local connections = self.connections

    connections[connection] = callback

    function connection:Disconnect()
        self.Connected = false
        connections[self] = nil
    end

    return connection
end

function Signal:Fire(...)
    for connection, callback in self.connections do
        if connection.Connected then
            task.spawn(callback, ...)
        end
    end
end

function Signal:Once(callback)
    local connection

    connection = self:Connect(function(...)
        connection:Disconnect()
        callback(...)
    end)

    return connection
end

function Signal:Wait()
    local thread = coroutine.running()

    self:Once(function(...)
        task.spawn(thread, ...)
    end)

    return coroutine.yield()
end

function Signal:DisconnectAll()
    for connection in self.connections do
        connection:Disconnect()
    end
end

SynapseLib.SynSignal = {
    new = function(...)
        return Signal.new()
    end,
}

SynapseLib.getproximitypromptduration = getproximitypromptduration or function(_3_am_gang)
    assert(typeof(_3_am_gang) == "Instance" and _3_am_gang.ClassName == "ProximityPrompt","bad argument #1 to 'getproximitypromptduration' (ProximityPrompt expected)")
    return _3_am_gang.HoldDuration 
end
SynapseLib.getsimulationradius = getsimulationradius or function(...)
local AssetQualityService = game:GetService("AssetQualityService")
local EncodingService = game:GetService("EncodingService")
    local LocalPlayer = game:GetService("Players")
    local Character = LocalPlayer and LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    local HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart")
    return gethiddenproperty(HumanoidRootPart,"simulationradius")
end
SynapseLib.setsimulationradius = setsimulationradius or function(Many)
    assert(typeof(Many) == "number","bad argument #1 to 'setsimulationradius' (number expected)")
    local LocalPlayer = game:GetService("Players")
    local Character = LocalPlayer and LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    local HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart")
    sethiddenproperty(HumanoidRootPart,"simulationradius",Many)
end

local HttpService = game:GetService("HttpService")

_G.DecompilerKey = _G.DecompilerKey or nil

_G.DecompilerOptions = _G.DecompilerOptions or {
    generated_names = "readable",
    indent = "tab",
}

if _G.DecompilerTelemetry == nil then
    _G.DecompilerTelemetry = true
end

if _G.DecompilerRuntimeContext == nil then
    _G.DecompilerRuntimeContext = true
end

local API_URL = "https://api.luacid.dev/decompile"
local KEY_URL = "https://luacid.dev/getkey"
local MAX_RETRIES = 3

local CONTEXT_MAGIC = "LUACCTX1"
local CONTEXT_CONTENT_TYPE = "application/vnd.luacid.decompile-context; version=1"
local BYTECODE_CONTENT_TYPE = "application/octet-stream"
local MAX_CONTEXT_BYTES = 16 * 1024
local MAX_CONTEXT_ENTRIES = 64
local MAX_CONTEXT_PARENTS = 16
local MAX_CONTEXT_NAME_BYTES = 128
local MAX_CONTEXT_PATH_BYTES = 512

local responseCache = {}

local function errorMessage(title, detail)
    local text = tostring(detail or "unknown error"):gsub("\r\n?", "\n")
    return "-- " .. title .. "\n-- " .. text:gsub("\n", "\n-- ")
end

local function buildUrl()
    local fields = {}
    if type(_G.DecompilerOptions) ~= "table" then
        return API_URL
    end
    for name, value in pairs(_G.DecompilerOptions) do
        fields[#fields + 1] = HttpService:UrlEncode(tostring(name))
            .. "="
            .. HttpService:UrlEncode(tostring(value))
    end
    if #fields == 0 then
        return API_URL
    end
    return API_URL .. "?" .. table.concat(fields, "&")
end

local function contextString(value, maxBytes)
    return if type(value) == "string" and #value > 0 and #value <= maxBytes then value else nil
end

local function instanceReference(value)
    local className = contextString(value.ClassName, MAX_CONTEXT_NAME_BYTES)
    local path = contextString(value:GetFullName(), MAX_CONTEXT_PATH_BYTES)
    if not className or not path then
        return nil
    end
    return className, path
end

local function runtimeReference(value)
    if type(value) ~= "userdata" then
        return nil
    end

    local valueType = typeof(value)
    if valueType == "Instance" then
        local className, path = instanceReference(value)
        if className then
            return { kind = "instance", class = className, path = path }
        end
    elseif valueType == "EnumItem" then
        local enumName = contextString(string.match(tostring(value.EnumType), "^Enum%.(.+)$"), MAX_CONTEXT_NAME_BYTES)
        if enumName then
            return { kind = "enum", name = enumName }
        end
    elseif valueType ~= "userdata" and contextString(valueType, MAX_CONTEXT_NAME_BYTES) then
        return { kind = "datatype", name = valueType }
    end

    return nil
end

local function buildRuntimeInfo(src, bytecode)
    local scriptOk, scriptClass, scriptPath = pcall(instanceReference, src)
    if not scriptOk or not scriptClass or not scriptPath then
        return nil
    end

    local parents = {}
    local parentOk, parent = pcall(function()
        return src.Parent
    end)

    while parentOk and parent and #parents < MAX_CONTEXT_PARENTS do
        local entryOk, parentName, parentClass, nextParent = pcall(function()
            return parent.Name, parent.ClassName, parent.Parent
        end)
        parentName = contextString(parentName, MAX_CONTEXT_NAME_BYTES)
        parentClass = contextString(parentClass, MAX_CONTEXT_NAME_BYTES)
        if not entryOk or not parentName or not parentClass then
            break
        end
        parents[#parents + 1] = { name = parentName, class = parentClass }
        parent = nextParent
    end

    local globals = {}
    if type(getsenv) == "function" then
        local environmentOk, environment = pcall(getsenv, src)
        if environmentOk and type(environment) == "table" then
            for name, value in pairs(environment) do
                local safeName = contextString(name, MAX_CONTEXT_NAME_BYTES)
                local referenceOk, reference = pcall(runtimeReference, value)
                if safeName and referenceOk and reference then
                    globals[#globals + 1] = { name = safeName, reference = reference }
                end
            end
        end
    end

    table.sort(globals, function(left, right)
        return left.name < right.name
    end)

    while #globals > MAX_CONTEXT_ENTRIES do
        globals[#globals] = nil
    end

    local context = {
        version = if #parents > 0 then 2 else 1,
        script = {
            class = scriptClass,
            path = scriptPath,
            parents = if #parents > 0 then parents else nil,
        },
        globals = globals,
    }

    local json = HttpService:JSONEncode(context)

    while #json > MAX_CONTEXT_BYTES and #globals > 0 do
        globals[#globals] = nil
        json = HttpService:JSONEncode(context)
    end

    while #json > MAX_CONTEXT_BYTES and #parents > 0 do
        parents[#parents] = nil
        if #parents == 0 then
            context.version = 1
            context.script.parents = nil
        end
        json = HttpService:JSONEncode(context)
    end

    if #json > MAX_CONTEXT_BYTES then
        return nil
    end
    return CONTEXT_MAGIC .. string.pack("<I4", #json) .. json .. bytecode
end

SynapseLib.decompile = decompile or function(src)
    assert(getscriptbytecode, "No getscriptbytecode function found. Please use a supported environment.")
    local ok, bytecode = pcall(getscriptbytecode, src)
    if not ok then
        return errorMessage("Failed to read script bytecode", bytecode)
    end

    local url = buildUrl()
    local hasKey = _G.DecompilerKey and _G.DecompilerKey ~= ""

    local body = bytecode
    local contentType = BYTECODE_CONTENT_TYPE

    if _G.DecompilerRuntimeContext then
        local infoOk, info = pcall(buildRuntimeInfo, src, bytecode)
        if infoOk and info then
            body = info
            contentType = CONTEXT_CONTENT_TYPE
        end
    end

    local cacheKey = url .. "\0" .. body
    local cached = responseCache[cacheKey]

    if cached then
        return cached
    end

    local headers = {
        ["Content-Type"] = contentType,
    }

    if hasKey then
        headers.Authorization = "Bearer " .. _G.DecompilerKey
    end

    if _G.DecompilerTelemetry then
        local executorOk, name, version = pcall(identifyexecutor)
        headers["X-Luacid-Executor"] = if executorOk and name then `{name} {version or ""}` else "unknown"
        headers["X-Luacid-PlaceId"] = string.format("%d", game.PlaceId)
        headers["X-Luacid-GameId"] = string.format("%d", game.GameId)
    end

    local waited = 0

    for attempt = 0, MAX_RETRIES do
        local sent, response = pcall(request, {
            Url = url,
            Method = "POST",
            Headers = headers,
            Body = body,
        })

        local status = sent and response and response.StatusCode

        if status == 200 then
            local source = tostring(response.Body)
            responseCache[cacheKey] = source
            if waited > 0 and not hasKey then
                return string.format("-- Rate limited: %.0fs spent waiting. Key raises your limits: %s\n\n", waited, KEY_URL) .. source
            end
            return source
        end

        local retryable = not status or status == 429 or status >= 500
        if attempt == MAX_RETRIES or not retryable then
            return errorMessage("Decompiler API request failed", if status then `HTTP {status}\n{tostring(response.Body)}` else response)
        end

        local responseHeaders = response and response.Headers or {}
        local delay = tonumber(responseHeaders["Retry-After"]) or 2 ^ attempt
        if status == 429 then
            waited += delay
        end

        warn(string.format("[Luacid] Request failed; retrying in %.1f seconds", delay))
        task.wait(delay)
    end

    return errorMessage("Decompiler API request failed", "unknown error")
end

local regex = {}
regex.__index = regex
local classes = {d="%d", w="[%w_]", s="%s"}
local escapes = {n="\n", t="\t", r="\r", f="\f", v="\v"}
local function word(c)
    return c:match(classes.w) ~= nil
end

function regex.new(pattern, flags)
    flags = flags or ""
    assert(not flags:find("[^ims]"), "Expected flags i, m or s")
    local ignore = flags:find("i")
    local multiline = flags:find("m")
    local dotAll = flags:find("s")
    local pos, count, size = 1, 0, 0
    local function peek()
        return pattern:sub(pos,pos)
    end
    local function check(ok)
        assert(ok, "Invalid or unsupported regex at byte "..pos)
    end
    local function take()
        local c = peek()
        check(c ~= "")
        pos = pos + 1
        return c
    end
    local function eat(c)
        if peek() == c then take() return true end
        return false
    end
    local function literal(c)
        return function(x)
            return x == c or (ignore and x:lower() == c:lower()) or false
        end, c
    end
    local function unit()
        local c = take()
        if c ~= "\\" then return literal(c) end
        c = take()
        local fmt = classes[c:lower()]
        if fmt then
            local invert = c ~= c:lower()
            return function(x) return (x:match(fmt) ~= nil) ~= invert end
        end
        check(escapes[c] or not c:match("%w"))
        return literal(escapes[c] or c)
    end
    local function charset()
        local invert, tests = eat("^"), {}
        while not eat("]") do
            local test, low = unit()
            if peek() == "-" and pattern:sub(pos+1,pos+1) ~= "]" then
                take()
                local _, high = unit()
                check(low and high and low <= high)
                local function inside(x) return low <= x and x <= high end
                test = function(x)
                    return inside(x) or (ignore and (inside(x:lower()) or inside(x:upper())))
                end
            end
            tests[#tests+1] = test
        end
        check(#tests > 0)
        return function(x)
            for _, test in ipairs(tests) do
                if test(x) then return not invert end
            end
            return invert
        end
    end

    local function node(op, arg, nextNode)
        size = size + 1
        assert(size <= 8192, "Regex too large")
        return {op=op, arg=arg, next=nextNode}
    end
    local function single(op,arg)
        return function(nextNode) return node(op,arg,nextNode) end
    end
    local expression
    local function atom(depth)
        if eat("(") then
            local id
            if eat("?") then check(eat(":"))
            else
                count = count + 1
                id = count
            end
            local body = expression(depth+1)
            check(eat(")"))
            if not id then return body end
            return function(tail)
                return node("save",2*id-1,body(node("save",2*id,tail)))
            end
        end
        if eat("^") then
            return single("assert",function(s,p) return p==1 or (multiline and s:sub(p-1,p-1)=="\n") end), true
        end
        if eat("$") then
            return single("assert",function(s,p) return p>#s or (multiline and s:sub(p,p)=="\n") end), true
        end
        local pair = pattern:sub(pos,pos+1)
        if pair=="\\b" or pair=="\\B" then
            pos = pos+2
            return single("assert",function(s,p)
                return (word(s:sub(p-1,p-1)) ~= word(s:sub(p,p))) == (pair=="\\b")
            end), true
        end
        if eat("[") then return single("char",charset()) end
        if eat(".") then return single("char",function(x) return dotAll or x~="\n" end) end
        check(not peek():find("[*+?{}]"))
        return single("char",unit())
    end
    local function number()
        local start = pos
        while peek():match("%d") do take() end
        return tonumber(pattern:sub(start,pos-1))
    end
    local function piece(depth)
        local build, anchor = atom(depth)
        local lo, hi
        if eat("*") then lo=0
        elseif eat("+") then lo=1
        elseif eat("?") then lo,hi=0,1
        elseif eat("{") then
            lo=number()
            if eat(",") then hi=number() else hi=lo end
            check(eat("}") and lo and lo<=1000 and (not hi or (hi>=lo and hi<=1000)))
        else return build end
        check(not anchor)
        local lazy = eat("?")
        return function(tail)
            if not hi then
                local fork = node("split")
                local body = build(fork)
                fork.arg, fork.next = body, tail
                if lazy then fork.arg, fork.next = tail, body end
                tail = fork
            else
                for _=lo+1,hi do
                    local body = build(tail)
                    if lazy then tail=node("split",tail,body)
                    else tail=node("split",body,tail) end
                end
            end
            for _=1,lo do
                size = size+1
                assert(size<=8192,"Regex too large")
                tail=build(tail)
            end
            return tail
        end
    end
    expression = function(depth)
        check(depth<=64)
        local branches = {}
        repeat
            local seq = {}
            while pos<=#pattern and peek()~=")" and peek()~="|" do
                seq[#seq+1]=piece(depth)
            end
            branches[#branches+1]=seq
        until not eat("|")
        return function(tail)
            local head
            for i=#branches,1,-1 do
                local seq, entry = branches[i], tail
                for j=#seq,1,-1 do entry=seq[j](entry) end
                if head then head=node("split",entry,head) else head=entry end
            end
            return head
        end
    end
    local build = expression(0)
    check(pos>#pattern)
    return setmetatable({head=build(node("accept")), groupCount=count}, Regex)
end

function regex:find(s,start)
    start = start or 1
    assert(start>=1 and start%1==0,"Expected a positive byte index")
    local seen, stack, steps = {}, {}, 0
    for first=start,#s+1 do
        local pc,p,history = self.head,first,nil
        while pc do
            steps=steps+1
            assert(steps<=1000000,"Regex search limit exceeded")
            local visited=seen[pc]
            if not visited then visited={} seen[pc]=visited end
            local nextNode=pc.next
            if visited[p] then nextNode=nil
            else
                visited[p]=true
                if pc.op=="char" then
                    if p<=#s and pc.arg(s:sub(p,p)) then p=p+1 else nextNode=nil end
                elseif pc.op=="assert" then
                    if not pc.arg(s,p) then nextNode=nil end
                elseif pc.op=="split" then
                    stack[#stack+1]={pc.next,p,history}
                    nextNode=pc.arg
                elseif pc.op=="save" then
                    history={pc.arg,p,history}
                else
                    local slots,groups={},{}
                    while history do
                        local k=history[1]
                        slots[k]=slots[k] or history[2]
                        history=history[3]
                    end
                    for i=1,self.groupCount do
                        if slots[2*i] then groups[i]=s:sub(slots[2*i-1],slots[2*i]-1) end
                    end
                    return {first=first,last=p-1,value=s:sub(first,p-1),groups=groups}
                end
            end
            pc=nextNode
            if not pc and #stack>0 then
                local frame=table.remove(stack)
                pc,p,history=frame[1],frame[2],frame[3]
            end
        end
    end
    return nil
end

function regex:test(s)
    return self:find(s) ~= nil
end

function regex:iter(s)
    local start=1
    return function()
        local m=self:find(s,start)
        if m then start=math.max(m.first+1,m.last+1) end
        return m
    end
end

function regex:findAll(s)
    local out={}
    for m in self:iter(s) do out[#out+1]=m end
    return out
end

function regex:replace(s,replacement)
    local out,from={},1
    for m in self:iter(s) do
        out[#out+1]=s:sub(from,m.first-1)
        if type(replacement)=="function" then
            out[#out+1]=replacement(m)
        else
            out[#out+1]=replacement:gsub("%$([%d$])",function(k)
                if k=="$" then return "$" end
                if k=="0" then return m.value end
                return m.groups[tonumber(k)] or ""
            end)
        end
        from=m.last+1
    end
    out[#out+1]=s:sub(from)
    return table.concat(out)
end

SynapseLib.getrenv = function(what_type,...)
    if what_type == "loadstring" then return function() error("loadstring Not available in RobloxScript Context") end  end
    if what_type == nil then return getfenv() end  
    return getfenv()[what_type],[[please dont use local a,b = getrenv()[type],
    because this is just getfenv with realistic loadstring]]
end

-- // Thanks Deso for this \\
local Service = game:GetService("MicroProfilerService")

local metatable = getrawmetatable(Service)
setreadonly(metatable,false)

local OldIndex,OldNewIndex,OldNameCall = metatable.__index,metatable.__newindex,metatable.__namecall

metatable.__index = function(self,key...)
    if self == Service then 
    error("attempt to index blacklisted method")
    end
end
metatable.__newindex = function(self,key,property...)
    if self == Service then 
     error("?match",0)
    end
end
metatable.__namecall = function(self,...)
    if self == Service then 
    error("?dematch",0)
    end 
end

setreadonly(metatable,true)

SynapseLib.getnilinstances = getnilinstances or function(...)
    local found = {}
    for _,obj in game:GetDescendants() do
        if obj.Parent == nil then 
            table.insert(found,obj)
            return found
        end
    end
end 

SynapseLib.hookmetamethod = function(object, method, callback)
    assert(type(method) == "string", "method must be a string")
    assert(type(callback) == "function", "callback must be a function")

    local mt = getrawmetatable(object)
    assert(mt, "metatable not found")

    local valid = {
        __index = true,
        __newindex = true,
        __namecall = true
    }

    assert(valid[method], "unknown metamethod: " .. method)

    local old = mt[method]

    setreadonly(mt, false)

    mt[method] = newcclosure(function(...)
        return callback(...)
    end)

    setreadonly(mt, true)

    return old
end

SynapseLib.getfpscap = getfpscap or function(...)
    return getfflag("TaskSchedulerTargetFps")
end
SynapseLib.setfpscap = setfpscap or function(Many)
    assert(typeof(Many) == "string" or typeof(Many) == "number","bad argument #1 to 'setfpscap' (string or number expected)")
    local is_num = typeof(Many) == "number"
    if is_num then Many = tostring(Many)
    setfflag("TaskSchedulerTargetFps",Many)
   end
end

SynapseLib.getactors = getactors or function(...)
    local found = {}
    for k,v in game:GetDescendants() do 
        if v:IsA("Actor") then 
            table.insert(found,v)
            return found
        end
    end
end

SynapseLib.run_on_actor = run_on_actor or function(...)
    pcall(function() setfflag("DebugRunParallelLuaOnMainThread",true) end)
    setfflag("DebugRunParallelLuaOnMainThread","true")
end

SynapseLib.Regex = {
    new = Regex.new or function(...)
        return regex.new
    end,

}


getgenv().syn = SynapseLib
getfenv().syn = SynapseLib
syn = SynapseLib

