-- A pandoc writer for org::words_per_file(). It prints one line for the text
-- that counts ("text<TAB>..."), one line for each table cell ("cell<TAB>...") and
-- one line for each code block that R marked ("chunk<TAB>..."). White space
-- separates the words. R counts them.

local out = {} -- the pieces of the text, or of the cell that is open
local cells = {} -- the text of each table cell
local skip = nil -- the open References section, { level = ... }
local blocks

-- Tags that can stand inside a word. Every other tag separates two words.
local in_word = {}
local tags = "a abbr b bdi bdo cite code del dfn em i ins kbd label mark q s "
  .. "samp small span strong sub sup time tspan u var wbr"
for tag in tags:gmatch("%S+") do
  in_word[tag] = true
end

local function put(text)
  if not skip then
    out[#out + 1] = text
  end
end

-- The text of <https://a.no> and <a@b.no> is the target.
local function is_address(link)
  local text = pandoc.utils.stringify(link.content)
  return link.target == text or link.target == "mailto:" .. text
end

local function inlines(list)
  for _, x in ipairs(list) do
    if x.t == "Str" then
      put(x.text)
    elseif x.t == "Space" or x.t == "SoftBreak" or x.t == "LineBreak" then
      put(" ")
    elseif x.t == "Code" then
      -- knitr replaces `r code` and `{r} code` with a value.
      if not (x.text:find("^r%s") or x.text:find("^{r}")) then
        put(x.text)
      end
    elseif x.t == "RawInline" then
      local tag = x.text:lower():match("^</?(%a[%w-]*)")
      if tag and not in_word[tag] then
        put(" ")
      end
    elseif x.t == "Note" then
      blocks(x.content)
    elseif x.t == "Image" then
      inlines(x.caption)
    elseif x.t == "Link" then
      if not is_address(x) then
        inlines(x.content)
      end
    elseif x.t ~= "Math" then
      inlines(x.content)
    end
  end
end

-- The text and the table cells of some blocks, also in a References section.
local function read_alone(list)
  local out_before, cells_before, skip_before = out, cells, skip
  out, cells, skip = {}, {}, nil
  blocks(list)
  local text, inner = table.concat(out), cells
  out, cells, skip = out_before, cells_before, skip_before
  return text, inner
end

local function add_cells(list)
  for _, cell in ipairs(list) do
    cells[#cells + 1] = cell
  end
end

local function table_block(tbl)
  blocks(tbl.caption.long)
  local function rows(list)
    for _, row in ipairs(list) do
      for _, cell in ipairs(row.cells) do
        local text, inner = read_alone(cell.contents)
        add_cells({ text })
        add_cells(inner)
      end
    end
  end
  rows(tbl.head.rows)
  for _, body in ipairs(tbl.bodies) do
    rows(body.head)
    rows(body.body)
  end
  rows(tbl.foot.rows)
end

local function is_html(x)
  return x.t == "RawBlock" and x.format:find("^html") ~= nil
end

-- The place of the </table> that closes the <table> at `from`, or nil when the
-- block at `from` opens no table or the table has no end.
local function table_end(list, from)
  local depth = 0
  for i = from, #list do
    if is_html(list[i]) then
      local tag = list[i].text:lower()
      if tag:find("^<table[%s>]") then
        depth = depth + 1
      elseif tag:find("^</table[%s>]") then
        depth = depth - 1
      end
    end
    if depth <= 0 then
      return i > from and i or nil
    end
  end
  return nil
end

-- The blocks of an HTML table, or nil when text would be lost. pandoc's
-- Markdown reader leaves the tags as raw blocks, so its HTML reader gets the tags
-- with a mark for each block between them. Then each block goes to its mark.
local function html_table(list)
  local html, marked = {}, {}
  for _, x in ipairs(list) do
    if is_html(x) then
      html[#html + 1] = x.text
    else
      marked[#marked + 1] = x
      html[#html + 1] = " org-block-" .. #marked .. " "
    end
  end
  local n_found = 0
  local function put_back(x)
    local found = pandoc.List()
    x:walk({
      Str = function(str)
        found:insert(marked[tonumber(str.text:match("^org%-block%-(%d+)$"))])
      end,
    })
    n_found = n_found + #found
    return #found > 0 and found or nil
  end
  local doc = pandoc.read(table.concat(html), "html"):walk({
    Plain = put_back,
    Para = put_back,
    Header = put_back,
  })
  -- The HTML reader drops some text, for example in <head>. That text counts.
  return n_found == #marked and doc.blocks or nil
end

function blocks(list)
  local skip_before = skip
  local i = 1
  while i <= #list do
    local x = list[i]
    put(" ")
    local last = is_html(x) and table_end(list, i)
    local html = last and html_table({ table.unpack(list, i, last) })
    if html then
      blocks(html)
      i = last
    elseif x.t == "Header" then
      if skip and x.level <= skip.level then
        skip = nil
      end
      local title = pandoc.utils.stringify(x.content)
      if not skip and (title == "References" or title == "Bibliography") then
        skip = { level = x.level }
      end
      inlines(x.content)
    elseif x.t == "Para" or x.t == "Plain" then
      inlines(x.content)
    elseif x.t == "LineBlock" then
      for _, line in ipairs(x.content) do
        inlines(line)
        put(" ")
      end
    elseif x.t == "BulletList" or x.t == "OrderedList" then
      for _, item in ipairs(x.content) do
        blocks(item)
      end
    elseif x.t == "DefinitionList" then
      for _, item in ipairs(x.content) do
        put(" ")
        inlines(item[1])
        for _, definition in ipairs(item[2]) do
          blocks(definition)
        end
      end
    elseif x.t == "Figure" then
      -- The image inside repeats the caption.
      blocks(x.caption.long)
    elseif x.t == "Table" then
      table_block(x)
    elseif x.t == "BlockQuote" or x.t == "Div" then
      blocks(x.content)
    end
    i = i + 1
  end
  put(" ")
  -- A References section ends with the block that holds its heading: a div, a
  -- quotation, a list item or a footnote. read_alone() does this for a cell.
  if skip ~= skip_before then
    skip = nil
  end
end

function Writer(doc)
  blocks(doc.blocks)
  local lines = { "text\t" .. table.concat(out):gsub("%s+", " ") }
  for _, cell in ipairs(cells) do
    lines[#lines + 1] = "cell\t" .. cell:gsub("%s+", " ")
  end
  doc:walk({
    CodeBlock = function(block)
      local class = block.classes[1] or ""
      if class:find("^org%-chunk%-%d+$") then
        lines[#lines + 1] = "chunk\t" .. class
      end
    end,
  })
  return table.concat(lines, "\n") .. "\n"
end
