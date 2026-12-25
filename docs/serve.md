# Serve an agent

Run `./my-agent serve` or `zhex run example.zhex serve`. The agent speaks the Agent Client Protocol on standard input and output. Keep both streams for the protocol. In your own events, use `console.err` for messages.

`./my-agent --llm serve` prints the methods it answers, the session options such as the model, what it sends while it works, and how it asks for a permission. Under `zhex run`, write `zhex run example.zhex llm serve`.

To use a compiled agent in a task, put this line in the task file. The command runs from the top of the worktree:

```text
agent: ./my-agent serve
```

## Sessions and options

Each new session gets a folder under the agent's home, `sessions/<id>`. It has its own `state.json` and `state.lock`. Loading the id continues that state. The step's `context.home` is the session folder. The default step opens the executor in the client's work folder and passes permission questions back to the client. A task's `model` and `thinking` reach a served agent the same way as any other: through the session config options it offers.

The client sees and changes the model and the thinking level the agent thinks with, as session config options: the same values, names and present choice as the executor offers, in its order. Other options of the executor stay hidden; its permission mode is the program's to choose.

There is always at least one model to choose, and one is chosen already: the executor's own until another is picked, so a new thread works at once. An executor that names no models gives one, `Default`, and choosing it changes nothing. A choice belongs to the conversation: it is kept in the session's folder, used by its next turn, and there again when the session is loaded, in the same program or a later one. It never changes the settings of the harness. Another model can change the thinking levels on offer, and the answer has the complete list. When a kept model is no longer offered, the executor's own is used, and the agent says so once in the conversation.

Learning the options starts the harness, which the first turn then uses, so it is not started twice; when that fails, the session opens all the same, with `Default` alone, and the first turn gives the error. Give `agent.Agent` `choose-model: false` to keep the model it was given.

## Prompts, progress and cancel

A text prompt adds one item and runs up to 20 steps, the same default as `run`. If work remains at the limit, the stop reason is `max_turn_requests`. The remaining items stay `next`. Only one prompt can run in a session at a time.

Each saved step sends a progress update. The final message gives the new item's result, or `blocked: ` and its reason. A failed step returns a protocol error. Its item stays next.

A cancel takes effect when `std/acp` reads it. During a prompt it reads input while waiting for the client to answer a request, such as a permission. Sending progress does not read input. Once the agent sees a cancel, it finishes the current step, saves it and answers `cancelled`. A long step cannot be interrupted this way. With no request to the client, the whole prompt can finish before the agent reads the cancel.

## Editors

Zed speaks the Agent Client Protocol. Add the agent under `agent_servers` in Zed's settings, then choose it in the Agent panel. This example runs the clerk from `example.zhex`:

```json
{
  "agent_servers": {
    "Zhex clerk": {
      "type": "custom",
      "command": "zhex",
      "args": ["run", "/full/path/to/zhex-agents/example.zhex", "serve"]
    }
  }
}
```

For a compiled agent, use its path as `command` and `["serve"]` as `args`. Any other editor that speaks the Agent Client Protocol works the same way.
