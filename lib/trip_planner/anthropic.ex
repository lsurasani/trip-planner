defmodule TripPlanner.Anthropic do
  require Logger

  @api_url "https://api.anthropic.com/v1/messages"
  @model "claude-sonnet-4-6"

  def request(prompt, pid) do
    api_key = Application.get_env(:trip_planner, :anthropic_api_key)

    body = %{
      model: @model,
      max_tokens: 16_000,
      stream: true,
      thinking: %{type: "enabled", budget_tokens: 10_000},
      messages: [%{role: "user", content: prompt}]
    }

    Process.put(:text_acc, "")
    Process.put(:sent_count, 0)

    case Req.post(@api_url,
           headers: [
             {"x-api-key", api_key},
             {"anthropic-version", "2023-06-01"}
           ],
           json: body,
           receive_timeout: 120_000,
           into: fn {:data, data}, {req, resp} ->
             data
             |> String.split("\n")
             |> Enum.each(&handle_sse_line(&1, pid))

             {:cont, {req, resp}}
           end
         ) do
      {:ok, _} -> :ok
      {:error, reason} -> send(pid, {:claude_error, inspect(reason)})
    end
  end

  defp handle_sse_line("data: " <> json_str, pid) do
    case Jason.decode(json_str) do
      {:ok,
       %{
         "type" => "content_block_delta",
         "delta" => %{"type" => "thinking_delta", "thinking" => chunk}
       }} ->
        Logger.debug("[Claude thinking] #{chunk}")

      {:ok,
       %{"type" => "content_block_delta", "delta" => %{"type" => "text_delta", "text" => chunk}}} ->
        new_text = Process.get(:text_acc, "") <> chunk
        Process.put(:text_acc, new_text)
        flush_complete_destinations(new_text, pid)

      {:ok, %{"type" => "message_stop"}} ->
        text = Process.get(:text_acc, "")
        sent = Process.get(:sent_count, 0)

        destination_blocks(text)
        |> Enum.drop(sent)
        |> Enum.each(&send(pid, {:claude_destination, &1}))

        send(pid, :claude_done)

      _ ->
        :ok
    end
  end

  defp handle_sse_line(_line, _pid), do: :ok

  defp flush_complete_destinations(text, pid) do
    sent = Process.get(:sent_count, 0)
    blocks = destination_blocks(text)
    complete_count = max(0, length(blocks) - 1)

    if complete_count > sent do
      blocks
      |> Enum.take(complete_count)
      |> Enum.drop(sent)
      |> Enum.each(&send(pid, {:claude_destination, &1}))

      Process.put(:sent_count, complete_count)
    end
  end

  defp destination_blocks(text) do
    ~r/(?=## Destination)/
    |> Regex.split(text)
    |> Enum.filter(&String.contains?(&1, "## Destination"))
    |> Enum.map(&String.trim/1)
  end
end
