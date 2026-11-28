---@meta

-- Editor-only definitions. Do not require this file from Rex.
-- Source: https://www.superlogical.com/rex/docs/reference/lua

---@class RexContext
---@field session_id? string
---@field block_id? string
---@field client_id? string
---@field origin? string
---@field server? string

---@alias RexCall fun(args?: table): table|nil, string|nil
---@alias RexHandler fun(ctx: RexContext, ev: table)

---@class RexAction
---@field name string Lowercase letters, digits, and underscores.
---@field title string Title in the command palette.
---@field run fun(ctx: RexContext, args: table): any
---@field description? string
---@field category? string
---@field keywords? string
---@field args? table Argument types (e.g. "string?") or a JSON Schema.
---@field repeats? boolean

---@class RexSession
---@field view RexCall Return the session's windows, layouts, and blocks.
---@field list_blocks RexCall
---@field list_clients RexCall
---@field describe_block RexCall
---@field new_window RexCall
---@field new_split RexCall
---@field new_block RexCall
---@field new_layer RexCall Create a floating layer in a window.
---@field close_window RexCall
---@field close_layer RexCall
---@field move_block RexCall
---@field swap_blocks RexCall
---@field detach_block RexCall
---@field float_block RexCall
---@field zoom_block RexCall
---@field resize_pane RexCall
---@field resize_layer RexCall
---@field raise_layer RexCall
---@field lower_layer RexCall
---@field move_window RexCall
---@field focus_block RexCall
---@field focus_window RexCall
---@field focus_direction RexCall
---@field focus_next_pane RexCall
---@field focus_previous_pane RexCall
---@field focus_next_window RexCall
---@field focus_previous_window RexCall
---@field set_label RexCall
---@field set_window_label RexCall
---@field set_block_label RexCall
---@field attach RexCall
---@field detach RexCall
---@field help RexCall

---@class RexConnection
---@field session RexSession Calls default to the current session unless using rex.server.
---@field block { call: fun(creator: string, method: string, args?: table): table|nil, string|nil }
---@field call fun(method: string, args?: table): table|nil, string|nil

---@class RexExecOptions
---@field cwd? string
---@field env? table<string, string|false>
---@field clear_env? boolean
---@field stdin? string
---@field timeout? number Seconds before terminating the command.
---@field stdout? boolean
---@field stderr? boolean
---@field text? boolean

---@class RexExecResult
---@field code integer Exit status, or -1 when a signal ended the command.
---@field signal? string
---@field stdout string
---@field stderr string
---@field timed_out boolean
---@field ok boolean

---@class RexExecHandle
---@field pid integer
---@field wait fun(self: RexExecHandle, seconds?: number): RexExecResult|nil, string|nil
---@field write fun(self: RexExecHandle, data: string): boolean|nil, string|nil
---@field close_stdin fun(self: RexExecHandle)
---@field kill fun(self: RexExecHandle, signal?: string|number)
---@field running fun(self: RexExecHandle): boolean

---@class RexExecStartOptions
---@field cwd? string
---@field env? table<string, string|false>
---@field clear_env? boolean
---@field stdin? string|boolean
---@field timeout? number
---@field stdout? boolean|fun(data: string)
---@field stderr? boolean|fun(data: string)
---@field text? boolean
---@field detach? boolean Let the command outlive its action, handler, or script.

---@class RexExec
---@overload fun(argv: string[], opts?: RexExecOptions): RexExecResult|nil, string|nil
---@field start fun(argv: string[], opts?: RexExecStartOptions): RexExecHandle|nil, string|nil

---@class RexTimer
---@field cancel fun(self: RexTimer)
---@field active fun(self: RexTimer): boolean

---@class Rex: RexConnection
---@field exec RexExec
---@field client { queue: fun(name: string, args?: table) }
---@field args table Arguments passed to a rex do script; absent in init.lua.
---@field session_id string Script only.
---@field block_id? string Script only.
rex = {}

---Bind a key or a >-separated sequence. Config only.
---@param key string
---@param action string|fun(ctx: RexContext, ev: table): boolean?
---@param args? table
function rex.bind(key, action, args) end

---Remove a key binding or a mode. Config only.
---@param key string|table
---@param target? string|function
---@return integer
function rex.unbind(key, target) end

---@param name string
---@param options? { exclusive?: boolean }
function rex.mode(name, options) end

---@param filter? { key?: string, mode?: string, action?: string }
---@return table[]
function rex.bindings(filter) end

---@return { name: string, exclusive: boolean, source: string }[]
function rex.modes() end

---Define an action at load time. API calls belong inside its run callback.
---@param action RexAction
function rex.action(action) end

---@param name string
---@param args? table
---@return any result
---@return string? error
function rex.invoke(name, args) end

rex.layout = {}

---@param options { flavor: string, options?: table }
---@return table
function rex.layout.block(options) end

---@param ratio number Share given to the first layout, from 0 to 1.
---@param a table
---@param b table
---@return table
function rex.layout.horizontal(ratio, a, b) end

---@param ratio number Share given to the first layout, from 0 to 1.
---@param a table
---@param b table
---@return table
function rex.layout.vertical(ratio, a, b) end

---Register an event handler at script load time. Does not work in init.lua.
---@param event string
---@param fn RexHandler
function rex.on(event, fn) end

---Wait for an event. Script only. Returns nil, "timeout" on timeout.
---@param event string
---@param filter? table|fun(ev: table, ctx: RexContext): boolean
---@param timeout? number Seconds.
---@return table? event
---@return RexContext|string? context_or_error
function rex.wait(event, filter, timeout) end

---@param seconds number
function rex.sleep(seconds) end

---@param code? integer
function rex.stop(code) end

---@param seconds number
---@param fn fun(ctx: RexContext)
---@return RexTimer
function rex.after(seconds, fn) end

---@param seconds number Must be greater than zero.
---@param fn fun(ctx: RexContext)
---@return RexTimer
function rex.every(seconds, fn) end

---Declare another server. Config only.
---@param host { label: string, endpoints?: string[], endpoint?: string, id?: string, icon?: string }
function rex.host(host) end

---@return string[]
function rex.servers() end

---@param label string
---@return RexConnection
function rex.server(label) end

rex.json = {}

---@param value any
---@param opts? { indent?: boolean }
---@return string? json
---@return string? error
function rex.json.encode(value, opts) end

---@param text string
---@return any value
---@return string? error
function rex.json.decode(text) end

---@overload fun(message: string)
---@param level "debug"|"info"|"warn"|"error"
---@param message string
function rex.log(level, message) end
