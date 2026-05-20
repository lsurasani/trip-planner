defmodule TripPlannerWeb.TripComponents do
  use Phoenix.Component

  @total_destinations 3

  attr :destinations_count, :integer, required: true

  def loading_indicator(assigns) do
    assigns = assign(assigns, :total, @total_destinations)

    ~H"""
    <div class="card bg-base-100 shadow-xl max-w-2xl mx-auto">
      <div class="card-body gap-5 items-center">
        <p class="text-center font-medium text-base-content/70">
          {loading_message(@destinations_count)}
        </p>
        <div class="flex items-center gap-3">
          <%= for i <- 1..@total do %>
            <div class="flex flex-col items-center gap-1.5">
              <div class={[
                "w-8 h-8 rounded-full flex items-center justify-center text-sm font-bold transition-all duration-500",
                if(i <= @destinations_count,
                  do: "bg-primary text-primary-content scale-110",
                  else: "bg-base-300 text-base-content/30"
                )
              ]}>
                {if i <= @destinations_count, do: "✓", else: i}
              </div>
              <span class={[
                "text-xs font-medium",
                if(i <= @destinations_count, do: "text-primary", else: "text-base-content/30")
              ]}>
                Destination {i}
              </span>
            </div>
            <%= if i < @total do %>
              <div class={[
                "w-8 h-px mb-5 transition-colors duration-500",
                if(i < @destinations_count, do: "bg-primary", else: "bg-base-300")
              ]}>
              </div>
            <% end %>
          <% end %>
        </div>
      </div>
    </div>
    """
  end

  defp loading_message(0), do: "Finding your perfect destinations..."
  defp loading_message(1), do: "Found 1 of 3 destinations — working on the rest..."
  defp loading_message(2), do: "Found 2 of 3 destinations — almost there..."
  defp loading_message(n) when n >= 3, do: "All 3 destinations found!"

  attr :text, :string, required: true

  def destination_card(assigns) do
    destination = parse_destination(assigns.text)
    assigns = assign(assigns, :destination, destination)

    ~H"""
    <div class="card bg-base-100 shadow-xl overflow-hidden">
      <div class="px-8 py-8 bg-primary/10 border-b border-base-200">
        <p class="text-xs font-mono font-bold text-primary/70 uppercase tracking-widest mb-2">
          Destination {@destination.number}
        </p>
        <h2 class="font-bold text-base-content text-3xl leading-tight mb-3">{@destination.name}</h2>
        <p
          :if={@destination.overview != ""}
          class="text-base text-base-content/60 italic leading-relaxed"
        >
          {@destination.overview}
        </p>
      </div>

      <div class="divide-y divide-base-200">
        <%= for {{name, content}, idx} <- Enum.with_index(@destination.sections) do %>
          <%= if String.contains?(name, "Itinerary") do %>
            <.itinerary_section name={name} content={content} odd={rem(idx, 2) == 1} />
          <% else %>
            <.bullet_section name={name} content={content} odd={rem(idx, 2) == 1} />
          <% end %>
        <% end %>
      </div>
    </div>
    """
  end

  defp parse_destination(text) do
    {number, name} =
      case Regex.run(~r/## Destination (\d+): (.+)/, text) do
        [_, n, name] -> {n, String.trim(name)}
        _ -> {"1", text}
      end

    body =
      text
      |> String.replace(~r/## Destination \d+:[^\n]+\n?/, "")
      |> String.trim()

    parts = Regex.split(~r/(?=### )/, body)

    overview =
      parts
      |> Enum.find("", &(not String.starts_with?(&1, "###")))
      |> String.trim()

    all_sections =
      parts
      |> Enum.filter(&String.starts_with?(&1, "###"))
      |> Enum.map(&parse_section/1)

    sections = Enum.reject(all_sections, fn {name, _} -> String.downcase(name) == "photos" end)

    %{number: number, name: name, overview: overview, sections: sections}
  end

  defp parse_section(text) do
    [header | rest] = String.split(text, "\n", parts: 2)
    name = header |> String.replace(~r/^###\s*/, "") |> String.trim()
    content = rest |> List.first("") |> String.trim()
    {name, content}
  end

  attr :name, :string, required: true
  attr :content, :string, required: true
  attr :odd, :boolean, default: false

  defp bullet_section(assigns) do
    name_lower = String.downcase(assigns.name)
    love? = String.contains?(name_lower, "love") or String.starts_with?(name_lower, "why")
    best_times? = String.contains?(name_lower, "best time") or String.contains?(name_lower, "when to visit")
    stay? = String.contains?(name_lower, "where to stay") or String.contains?(name_lower, "stay")
    transport? = String.contains?(name_lower, "getting around") or String.contains?(name_lower, "transport")
    bullets = parse_bullets(assigns.content)

    color =
      cond do
        love? -> "text-success"
        best_times? -> "text-info"
        stay? -> "text-accent"
        transport? -> "text-secondary"
        true -> "text-warning"
      end

    dot_color =
      cond do
        love? -> "bg-success"
        best_times? -> "bg-info"
        stay? -> "bg-accent"
        transport? -> "bg-secondary"
        true -> "bg-warning"
      end

    icon =
      cond do
        love? -> "✦"
        best_times? -> "◷"
        stay? -> "◉"
        transport? -> "⟳"
        true -> "◈"
      end

    assigns =
      assigns
      |> assign(:bullets, bullets)
      |> assign(:color, color)
      |> assign(:dot_color, dot_color)
      |> assign(:icon, icon)

    ~H"""
    <details class="group">
      <summary class={[
        "flex items-center gap-2 px-6 py-4 cursor-pointer list-none select-none hover:bg-base-200/50 transition-colors",
        if(@odd, do: "bg-base-200/20", else: "")
      ]}>
        <span class={["text-sm", @color]}>{@icon}</span>
        <span class={["text-xs font-bold uppercase tracking-widest", @color]}>{@name}</span>
        <span class="ml-auto text-base-content/30 text-xs transition-transform group-open:rotate-180">▼</span>
      </summary>
      <div class={[
        "px-6 pb-5 pt-3",
        if(@odd, do: "bg-base-200/20", else: "")
      ]}>
        <ul class="space-y-3">
          <li :for={item <- @bullets} class="flex gap-3 text-sm leading-relaxed text-base-content/80">
            <span class={["flex-none mt-2 w-1.5 h-1.5 rounded-full", @dot_color]}></span>
            <span>{render_inline(item)}</span>
          </li>
        </ul>
      </div>
    </details>
    """
  end

  attr :name, :string, required: true
  attr :content, :string, required: true
  attr :odd, :boolean, default: false

  defp itinerary_section(assigns) do
    days = parse_days(assigns.content)
    assigns = assign(assigns, :days, days)

    ~H"""
    <details class="group">
      <summary class={[
        "flex items-center gap-2 px-6 py-4 cursor-pointer list-none select-none hover:bg-base-200/50 transition-colors",
        if(@odd, do: "bg-base-200/20", else: "")
      ]}>
        <span class="text-info text-sm">◎</span>
        <span class="text-xs font-bold uppercase tracking-widest text-info">{@name}</span>
        <span class="ml-auto text-base-content/30 text-xs transition-transform group-open:rotate-180">▼</span>
      </summary>
      <div class={[
        "px-6 pb-5 pt-3",
        if(@odd, do: "bg-base-200/20", else: "")
      ]}>
        <ol class="space-y-4">
          <li :for={{day_num, activity} <- @days} class="flex gap-3 text-sm leading-relaxed">
            <div class="flex-none pt-0.5">
              <span class="inline-flex items-center justify-center w-6 h-6 rounded-full bg-primary/15 text-primary text-xs font-bold">
                {day_num}
              </span>
            </div>
            <p class="text-base-content/80">{activity}</p>
          </li>
        </ol>
      </div>
    </details>
    """
  end

  defp parse_bullets(content) do
    content
    |> String.split("\n")
    |> Enum.filter(&String.starts_with?(&1, "- "))
    |> Enum.map(&String.replace_prefix(&1, "- ", ""))
    |> Enum.reject(&(String.trim(&1) == ""))
  end

  defp render_inline(text) do
    parts = Regex.split(~r/\*\*(.+?)\*\*/, text, include_captures: true)

    html =
      Enum.map_join(parts, "", fn part ->
        case Regex.run(~r/^\*\*(.+?)\*\*$/, part) do
          [_, inner] ->
            "<strong>#{Phoenix.HTML.html_escape(inner) |> Phoenix.HTML.safe_to_string()}</strong>"

          _ ->
            Phoenix.HTML.html_escape(part) |> Phoenix.HTML.safe_to_string()
        end
      end)

    Phoenix.HTML.raw(html)
  end

  defp parse_days(content) do
    Regex.scan(~r/\*\*Day (\d+):\*\*\s*(.+)/, content)
    |> Enum.map(fn [_, day, activity] -> {day, String.trim(activity)} end)
  end
end
