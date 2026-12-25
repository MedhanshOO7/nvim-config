-- Templates for system design notes, inserted below the cursor.
local M = {}

local templates = {
    architecture = [[
```mermaid
flowchart LR
    client[Client] --> lb[Load balancer]
    lb --> api[API service]
    api --> cache[(Cache)]
    api --> db[(Database)]
    api --> queue[[Queue]\]
    queue --> worker[Worker]
    worker --> db
```]],
    sequence = [[
```mermaid
sequenceDiagram
    participant C as Client
    participant A as API
    participant D as Database
    C->>A: Request
    A->>D: Query
    D-->>A: Rows
    A-->>C: Response
```]],
    design = [[
# System design: 

## Requirements

- Functional:
- Non-functional (latency, availability, consistency):

## Scale estimates

| Quantity | Estimate | Reasoning |
| --- | --- | --- |
| Requests per second | | |
| Storage per year | | |

## API

## Data model

## Architecture

```mermaid
flowchart LR
    client[Client] --> api[API service]
    api --> db[(Database)]
```

## Deep dives

## Bottlenecks and failure modes

## Trade-offs]],
}

function M.insert(name)
    local text = templates[name]:gsub("%]\\%]", "]]")
    local lines = vim.split(text, "\n")
    local row = vim.api.nvim_win_get_cursor(0)[1]
    local blank = vim.api.nvim_get_current_line() == ""
    vim.api.nvim_buf_set_lines(0, blank and row - 1 or row, row, false, lines)
end

return M
