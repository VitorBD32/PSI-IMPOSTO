module DecimalInput
  extend ActiveSupport::Concern

  class_methods do
    def parses_decimal(*attributes)
      attributes.each do |attribute|
        define_method("#{attribute}=") do |value|
          super(self.class.parse_decimal(value))
        end
      end
    end

    def parse_decimal(value)
      return value if value.is_a?(Numeric) || value.nil?

      string = value.to_s.strip.gsub(/[^\d,.-]/, "")
      return nil if string.empty?

      if string.include?(",")
        string = string.delete(".").tr(",", ".")
      elsif string.match?(/\A-?\d{1,3}(\.\d{3})+\z/)
        string = string.delete(".")
      end

      string
    end
  end
end
