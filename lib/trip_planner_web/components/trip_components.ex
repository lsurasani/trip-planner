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
      <div class="px-6 py-5 bg-primary/10 border-b border-base-200">
        <div class="flex items-center gap-3 mb-1">
          <span class="badge badge-primary font-mono font-bold text-sm">{@destination.number}</span>
          <h2 class="font-bold text-base-content text-lg leading-snug">{@destination.name}</h2>
        </div>
        <p
          :if={@destination.overview != ""}
          class="text-sm text-base-content/60 italic mt-2 leading-relaxed"
        >
          {@destination.overview}
        </p>
      </div>

      <.photo_carousel :if={@destination.photo_terms != []} terms={@destination.photo_terms} />

      <div class="divide-y divide-base-200">
        <%= for {name, content} <- @destination.sections do %>
          <%= if String.contains?(name, "Itinerary") do %>
            <.itinerary_section name={name} content={content} />
          <% else %>
            <.bullet_section name={name} content={content} />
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

    {photo_sections, sections} = Enum.split_with(all_sections, fn {name, _} ->
      String.downcase(name) == "photos"
    end)

    photo_terms =
      photo_sections
      |> Enum.flat_map(fn {_, content} -> parse_bullets(content) end)

    %{number: number, name: name, overview: overview, sections: sections, photo_terms: photo_terms}
  end

  defp parse_section(text) do
    [header | rest] = String.split(text, "\n", parts: 2)
    name = header |> String.replace(~r/^###\s*/, "") |> String.trim()
    content = rest |> List.first("") |> String.trim()
    {name, content}
  end

  attr :terms, :list, required: true

  defp photo_carousel(assigns) do
    ~H"""
    <div class="carousel w-full h-52">
      <%= for {term, i} <- Enum.with_index(@terms) do %>
        <div id={"slide-#{i}"} class="carousel-item w-full">
          <img
            src={"https://source.unsplash.com/featured/800x400/?#{URI.encode(term)}"}
            class="w-full object-cover"
            alt={term}
          />
        </div>
      <% end %>
    </div>
    <div class="flex justify-center gap-2 py-2 bg-base-100">
      <%= for {_term, i} <- Enum.with_index(@terms) do %>
        <a href={"#slide-#{i}"} class="w-2 h-2 rounded-full bg-base-300 hover:bg-primary transition-colors">
        </a>
      <% end %>
    </div>
    """
  end

  attr :name, :string, required: true
  attr :content, :string, required: true

  defp bullet_section(assigns) do
    name_lower = String.downcase(assigns.name)
    love? = String.contains?(name_lower, "love") or String.starts_with?(name_lower, "why")
    best_times? = String.contains?(name_lower, "best time") or String.contains?(name_lower, "when to visit")
    stay? = String.contains?(name_lower, "where to stay") or String.contains?(name_lower, "stay")
    transport? = String.contains?(name_lower, "getting around") or String.contains?(name_lower, "transport")
    bullets = parse_bullets(assigns.content)

    assigns =
      assigns
      |> assign(:love?, love?)
      |> assign(:best_times?, best_times?)
      |> assign(:stay?, stay?)
      |> assign(:transport?, transport?)
      |> assign(:bullets, bullets)

    ~H"""
    <div class="px-5 py-4">
      <h3 class={[
        "text-xs font-bold uppercase tracking-widest mb-3 flex items-center gap-1.5",
        cond do
          @love? -> "text-success"
          @best_times? -> "text-info"
          @stay? -> "text-accent"
          @transport? -> "text-secondary"
          true -> "text-warning"
        end
      ]}>
        <span>{cond do
          @love? -> "✦"
          @best_times? -> "◷"
          @stay? -> "◉"
          @transport? -> "⟳"
          true -> "◈"
        end}</span>
        {@name}
      </h3>
      <ul class="space-y-2">
        <li :for={item <- @bullets} class="flex gap-2 text-sm text-base-content/80">
          <span class={[
            "flex-none mt-0.5",
            cond do
              @love? -> "text-success"
              @best_times? -> "text-info"
              @stay? -> "text-accent"
              @transport? -> "text-secondary"
              true -> "text-warning"
            end
          ]}>
            {cond do
              @love? -> "✓"
              @best_times? -> "◈"
              @stay? -> "◉"
              @transport? -> "⟳"
              true -> "△"
            end}
          </span>
          <span>{render_inline(item)}</span>
        </li>
      </ul>
    </div>
    """
  end

  attr :name, :string, required: true
  attr :content, :string, required: true

  defp itinerary_section(assigns) do
    days = parse_days(assigns.content)
    assigns = assign(assigns, :days, days)

    ~H"""
    <details class="group">
      <summary class="flex items-center gap-2 px-5 py-3.5 cursor-pointer list-none select-none hover:bg-base-200/60 transition-colors">
        <span class="text-info text-xs">◎</span>
        <span class="text-xs font-bold uppercase tracking-widest text-base-content/70">{@name}</span>
        <span class="ml-auto text-base-content/30 text-xs transition-transform group-open:rotate-180">
          ▼
        </span>
      </summary>
      <div class="px-5 pb-5">
        <ol class="space-y-3">
          <li :for={{day_num, activity} <- @days} class="flex gap-3 text-sm">
            <div class="flex-none pt-0.5">
              <span class="inline-flex items-center justify-center w-6 h-6 rounded-full bg-primary/15 text-primary text-xs font-bold">
                {day_num}
              </span>
            </div>
            <p class="text-base-content/80 leading-snug">{activity}</p>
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
