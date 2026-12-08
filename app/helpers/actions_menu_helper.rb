# The ⋯ menu of a thing that can be edited and deleted (a set, a logged exercise, a split, a workout day,
# an exercise of the catalogue): actions_menu with menu_link and menu_delete items.
module ActionsMenuHelper
  # The ⋯ button wherever something can be edited and deleted: it opens a menu of the items given in
  # the block (menu_link, menu_delete). Fixed positioning lets the menu out of a scrolling table.
  def actions_menu(name, &)
    label = t("actions_menu_helper.actions_for", name:)
    toggle = tag.button(icon_tag("ellipsis"), type: "button", class: "btn btn-link btn-sm actions-toggle", title: label,
                                              aria: { expanded: false, label: },
                                              data: { bs_toggle: "dropdown", bs_popper_config: { strategy: "fixed" }.to_json })
    tag.div(toggle + tag.ul(capture(&), class: "dropdown-menu dropdown-menu-end"), class: "dropdown actions-menu")
  end

  def menu_link(label, path, icon: "pen", **)
    tag.li(link_to(safe_join([icon_tag(icon), label], " "), path, class: "dropdown-item", **))
  end

  def menu_button(label, path, icon:, method: :patch)
    tag.li(button_to(path, method:, class: "dropdown-item") { safe_join([icon_tag(icon), label], " ") })
  end

  # Deleting is an × everywhere, and asks first when confirm is given.
  def menu_delete(label, path, confirm: nil, **)
    form = { data: { turbo_confirm: confirm }.compact }
    tag.li(button_to(path, method: :delete, class: "dropdown-item text-danger", form:, **) do
      safe_join([icon_tag("xmark"), label], " ")
    end)
  end

  # The moves a row otherwise only gets by dragging, for the keyboard and screen readers: hidden until
  # Tab reaches them (.visually-hidden-focusable), so a finger sees the row as before. up_path and down_path are
  # move paths (nil at the ends of the list); the block adds the row's other moves (into or out of a card).
  def row_moves(name, up_path: nil, down_path: nil, &extra)
    buttons = { "arrow-up" => [up_path, "move_up"], "arrow-down" => [down_path, "move_down"] }.filter_map do |icon, (path, key)|
      next unless path

      label = safe_join([icon_tag(icon), t("actions_menu_helper.#{key}")], " ")
      button_to(path, method: :patch, class: "btn btn-light btn-sm") { label }
    end
    buttons << capture(&extra) if extra
    return if buttons.empty?

    tag.div(safe_join(buttons), class: "row-moves visually-hidden-focusable", role: "group",
                                aria: { label: t("actions_menu_helper.moves_for", name:) })
  end

  def icon_tag(name)
    tag.i(class: "fa-solid fa-#{name}", aria: { hidden: true })
  end
end
