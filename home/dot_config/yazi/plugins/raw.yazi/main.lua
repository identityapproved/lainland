--- Preview camera RAW files from their embedded JPEG (exiftool), no demosaic.
local M = {}

-- EXIF Orientation of the RAW; the embedded preview carries none of its own.
local ROTATE = { ["3"] = 180, ["6"] = 90, ["8"] = 270 }

function M:peek(job)
	local start, cache = os.clock(), ya.file_cache(job)
	if not cache then
		return
	end
	local ok, err = self:preload(job)
	if not ok or err then
		return ya.preview_widget(job, err)
	end
	ya.sleep(math.max(0, rt.preview.image_delay / 1000 + start - os.clock()))
	local _, err = ya.image_show(cache, job.area)
	ya.preview_widget(job, err)
end

function M:seek() end

function M:preload(job)
	local cache = ya.file_cache(job)
	if not cache or fs.cha(cache) then
		return true
	end

	local path = tostring(job.file.path)
	local out, err = Command("exiftool")
		:arg({ "-b", "-PreviewImage", path })
		:stdout(Command.PIPED)
		:stderr(Command.NULL)
		:output()
	if not out then
		return true, Err("Failed to start `exiftool`, error: %s", err)
	elseif #out.stdout == 0 then
		return false, Err("No embedded preview in this RAW file")
	end

	local jpg = Url(tostring(cache) .. ".jpg")
	local ok, err = fs.write(jpg, out.stdout)
	if not ok then
		return true, Err("Failed to write preview, error: %s", err)
	end

	local o = Command("exiftool"):arg({ "-s3", "-n", "-Orientation", path }):stdout(Command.PIPED):output()
	local rot = o and ROTATE[o.stdout:match("%d")] or 0

	local size = string.format("%dx%d>", rt.preview.max_width, rt.preview.max_height)
	local status, err = require("magick")
		.with_limit()
		:arg({ "JPG:" .. tostring(jpg), "-rotate", rot, "-strip", "-thumbnail", size })
		:arg({ "-quality", rt.preview.image_quality, "WEBP:" .. tostring(cache) })
		:status()
	fs.remove("file", jpg)

	if not status then
		return true, Err("Failed to start `magick`, error: %s", err)
	elseif not status.success then
		return false, Err("`magick` exited with error code: %s", status.code)
	end
	return true
end

function M:spot(job) require("file"):spot(job) end

return M
