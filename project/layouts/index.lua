-- layouts/index.lua —— 索引版面的柱
--
-- 索引每段框外有一个柱，写这一段第一条和最后一条的柱用键，如“あまの＝あもお”。
-- 做法与正文的柱相同：每条索引分配编号，写进属性 honka@idxattr；
-- output routine 收到一段后按出现顺序取出编号，记下首末两条的柱用键。
-- 由 layouts/index.tex 载入。

local keys = {}     -- 编号 -> 柱用键
local hashira = {}  -- 段号 -> { 首条的键, 末条的键 }

function honka.idx_new(yomi)
  local id = #keys + 1
  keys[id] = honka.hashira_key(yomi)
  return id
end

function honka.idx_collect(boxnum, slot)
  local order = honka.collect_attr(boxnum, "honka@idxattr")
  if #order == 0 then
    hashira[slot] = nil
  else
    hashira[slot] = { keys[order[1]], keys[order[#order]] }
  end
end

-- 输出第 slot 段的柱；首末相同时只写一个
function honka.idx_print(slot)
  local h = hashira[slot]
  if not h then return end
  tex.sprint(-2, h[1])
  if h[2] ~= h[1] then
    tex.sprint(honka.atletter, "\\honka@idx@hashirasep ")
    tex.sprint(-2, h[2])
  end
end

function honka.idx_clear()
  hashira = {}
end

-- 横排、从右往左读的文字：逐字倒排（“總目次” → “次目總”）
function honka.reverse(s)
  local t = {}
  for _, c in utf8.codes(s) do
    table.insert(t, 1, utf8.char(c))
  end
  tex.sprint(-2, table.concat(t))
end
