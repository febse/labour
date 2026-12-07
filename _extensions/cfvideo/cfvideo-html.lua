-- Shared helpers: one place that writes the <video> markup.
local M = {}

local function esc(s)
  return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"))
end
M.esc = esc

function M.meta_string(meta, key, default)
  local v = meta[key]
  if v == nil then return default end
  local s = pandoc.utils.stringify(v)
  if s == "" then return default end
  return s
end

-- Video id = the reference without folders and without a .mp4/.webm extension.
function M.video_id(ref)
  local name = ref:gsub("[?#].*$", ""):match("([^/]+)$") or ref
  return (name:gsub("%.[Mm][Pp]4$", ""):gsub("%.[Ww][Ee][Bb][Mm]$", ""))
end

-- Absolute URLs ("https://..." or "/...") are kept. Anything else is a video id
-- put into the `videos-url` template from _quarto.yml, e.g.
--   videos-url: "https://<worker>.workers.dev/videos/labour/{id}-bg.mp4"
-- A template without {id} is treated as a prefix: <prefix>/<id>.mp4.
function M.video_url(template, ref)
  if ref:match("^https?://") or ref:sub(1, 1) == "/" then return ref end
  local id = M.video_id(ref)
  if template:find("{id}", 1, true) then
    return (template:gsub("{id}", function() return id end))
  end
  return (template:gsub("/+$", "")) .. "/" .. id .. ".mp4"
end

M.URL_KEY = "videos-url"

function M.is_video(src)
  local s = src:lower():gsub("[?#].*$", "")
  return s:match("%.mp4$") ~= nil or s:match("%.webm$") ~= nil
end

local function project_file_exists(rel)
  local root = (quarto and quarto.project and quarto.project.directory) or "."
  local f = io.open(root .. "/" .. rel, "r")
  if not f then return false end
  f:close()
  return true
end

-- Poster for a video, as a path relative to the current page:
--   1. poster="..." given explicitly (used as is),
--   2. <videos-poster-dir>/<id>.jpg if that file exists in the repo,
--   3. the generic poster `videos-poster-default` (project-relative), if it exists,
--   4. otherwise none.
-- Quarto rewrites path-like project settings relative to the current page
-- ("posters" becomes "../posters" in a subfolder); undo that to get a
-- project-relative path.
local function project_rel(path)
  local prev
  repeat
    prev = path
    path = path:gsub("^%./", ""):gsub("^%.%./", "")
  until path == prev
  return path
end

function M.poster_url(meta, id, explicit)
  if explicit and explicit ~= "" then return explicit end
  local offset = (quarto and quarto.project and quarto.project.offset) or "."
  if offset == "" then offset = "." end
  local dir = project_rel(M.meta_string(meta, "videos-poster-dir", "posters"))
  local own = dir .. "/" .. id .. ".jpg"
  if project_file_exists(own) then return offset .. "/" .. own end
  local generic = project_rel(M.meta_string(meta, "videos-poster-default", dir .. "/default.svg"))
  if project_file_exists(generic) then return offset .. "/" .. generic end
  return nil
end

-- opts: url, poster, title, caption, loop, id
function M.html(opts)
  local attrs = { 'controls', 'playsinline', 'preload="none"', 'style="width:100%;height:auto"' }
  if opts.loop then table.insert(attrs, 'loop') end
  if opts.poster then table.insert(attrs, 'poster="' .. esc(opts.poster) .. '"') end
  if opts.title and opts.title ~= "" then table.insert(attrs, 'aria-label="' .. esc(opts.title) .. '"') end
  local mime = opts.url:lower():match("%.webm") and "video/webm" or "video/mp4"
  if opts.inline then
    return '<video ' .. table.concat(attrs, " ") .. '><source src="' .. esc(opts.url) .. '" type="' .. mime .. '"></video>'
  end
  local out = {}
  table.insert(out, '<figure class="cfvideo"' .. (opts.id and opts.id ~= "" and (' id="' .. esc(opts.id) .. '"') or "") .. '>')
  table.insert(out, '<video ' .. table.concat(attrs, " ") .. '>')
  table.insert(out, '<source src="' .. esc(opts.url) .. '" type="' .. mime .. '">')
  table.insert(out, '<a href="' .. esc(opts.url) .. '">Download the video</a>')
  table.insert(out, '</video>')
  if opts.caption and opts.caption ~= "" then
    table.insert(out, '<figcaption>' .. esc(opts.caption) .. '</figcaption>')
  end
  table.insert(out, '</figure>')
  return table.concat(out, "\n")
end

return M
