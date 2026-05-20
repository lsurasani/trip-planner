defmodule TripPlanner.ResponseParser do
  def start(lv_pid) do
    spawn(fn -> loop(lv_pid, "", 0) end)
  end

  defp loop(lv_pid, text_acc, sent_count) do
    receive do
      {:claude_chunk, chunk} ->
        new_text = text_acc <> chunk
        new_sent = flush_complete_destinations(new_text, sent_count, lv_pid)
        loop(lv_pid, new_text, new_sent)

      :claude_done ->
        destination_blocks(text_acc)
        |> Enum.drop(sent_count)
        |> Enum.each(&send(lv_pid, {:claude_destination, &1}))

        send(lv_pid, :claude_done)

      {:claude_error, reason} ->
        send(lv_pid, {:claude_error, reason})
    end
  end

  defp flush_complete_destinations(text, sent, lv_pid) do
    blocks = destination_blocks(text)
    complete_count = max(0, length(blocks) - 1)

    if complete_count > sent do
      blocks
      |> Enum.take(complete_count)
      |> Enum.drop(sent)
      |> Enum.each(&send(lv_pid, {:claude_destination, &1}))

      complete_count
    else
      sent
    end
  end

  defp destination_blocks(text) do
    ~r/(?=## Destination)/
    |> Regex.split(text)
    |> Enum.filter(&String.contains?(&1, "## Destination"))
    |> Enum.map(&String.trim/1)
  end
end
