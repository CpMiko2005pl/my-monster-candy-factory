--!strict
-- A capped pool: nothing is created past `cap`, acquire() then returns nil and the caller skips the detail.
export type Pool<T> = {
	acquire: () -> T?,
	release: (T) -> (),
	total: () -> number,
	free: () -> number,
	setCap: (number) -> (),
	destroy: ((T) -> ())?,
	drain: () -> (),
}

local Pool = {}

function Pool.new<T>(make: () -> T, reset: (T) -> (), cap: number, dispose: ((T) -> ())?): Pool<T>
	local idle: { T } = {}
	local made = 0
	local limit = cap
	local pool = {} :: Pool<T>
	function pool.acquire()
		local item = table.remove(idle)
		if item == nil then
			if made >= limit then
				return nil
			end
			made += 1
			item = make()
		end
		return item
	end
	function pool.release(item: T)
		reset(item)
		if made > limit then
			made -= 1
			if dispose then
				dispose(item)
			end
		else
			table.insert(idle, item)
		end
	end
	function pool.total()
		return made
	end
	function pool.free()
		return #idle
	end
	function pool.setCap(n: number)
		limit = n
	end
	function pool.drain()
		for _, item in idle do
			if dispose then
				dispose(item)
			end
		end
		made -= #idle
		table.clear(idle)
	end
	return pool
end

return Pool
