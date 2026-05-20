defmodule TripPlanner.Anthropic do
  require Logger

  @callback request(String.t(), String.t(), pid()) :: :ok
  @callback request_sync(String.t(), String.t()) :: {:ok, String.t()} | {:error, term()}

  @api_url "https://api.anthropic.com/v1/messages"
  @model "claude-sonnet-4-6"

  def request_sync(system, prompt) do
    api_key = Application.get_env(:trip_planner, :anthropic_api_key)

    body = %{
      model: @model,
      max_tokens: 200,
      system: system,
      messages: [%{role: "user", content: prompt}]
    }

    case Req.post(@api_url,
           headers: [
             {"x-api-key", api_key},
             {"anthropic-version", "2023-06-01"}
           ],
           json: body,
           receive_timeout: 30_000
         ) do
      {:ok, %{body: %{"content" => [%{"text" => text} | _]}}} -> {:ok, text}
      {:error, reason} -> {:error, inspect(reason)}
    end
  end

  def request(system, prompt, pid) do
    api_key = Application.get_env(:trip_planner, :anthropic_api_key)

    body = %{
      model: @model,
      max_tokens: 16_000,
      stream: true,
      thinking: %{type: "enabled", budget_tokens: 10_000},
      system: system,
      messages: [%{role: "user", content: prompt}]
    }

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
        send(pid, {:claude_chunk, chunk})

      {:ok, %{"type" => "message_stop"}} ->
        send(pid, :claude_done)

      _ ->
        :ok
    end
  end

  defp handle_sse_line(_line, _pid), do: :ok
end
