module ApplicationHelper
  def reais(value)
    number_to_currency(value, unit: "R$", separator: ",", delimiter: ".", format: "%u %n", precision: 2)
  end

  def percentual(rate)
    number_to_percentage(rate.to_d * 100, precision: 2, separator: ",", delimiter: ".")
  end

  def nav_link(label, path)
    current = current_page?(path)
    link_to label, path, aria: { current: (current ? "page" : nil) }
  end
end
