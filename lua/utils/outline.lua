local headings = vim.treesitter.query.parse("markdown", [[
    (atx_heading heading_content: (inline) @title)
    (setext_heading (paragraph) @title)
]])

return function(_, ctx)
    local buf = ctx.filter.current_buf
    local parser = vim.treesitter.get_parser(buf, "markdown", { error = false })
    if not parser then
        return {}
    end

    local tree = parser:parse()[1]
    if not tree then
        return {}
    end

    local items, stack = {}, {}
    for _, node in headings:iter_captures(tree:root(), buf) do
        local row, col = node:start()
        local text = vim.trim(vim.treesitter.get_node_text(node, buf):gsub("%s+", " "))
        local heading = node:parent()
        local marker = heading:named_child(0):type()
        local level = tonumber(marker:match("atx_h(%d)_marker"))
        if not level then
            level = heading:named_child(1):type() == "setext_h1_underline" and 1 or 2
        end

        while #stack > 0 and stack[#stack].level >= level do
            table.remove(stack)
        end
        local parent = stack[#stack]
        local item = {
            text = text,
            name = text,
            kind = "String",
            buf = buf,
            pos = { row + 1, col },
            depth = #stack,
            level = level,
            tree = true,
            parent = parent,
            last = true,
        }
        if parent and parent.last_child then
            parent.last_child.last = false
        end
        if parent then
            parent.last_child = item
        end
        items[#items + 1] = item
        stack[#stack + 1] = item
    end
    return items
end
