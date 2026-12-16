module RecipeImport
  # Brings what was read (from a page or from a pasted text) back within the limits of Recipe. Each one that had to be
  # cut or moved adds its key to `clamped`, so that the person is told to check it.
  module Limits
    def self.clamp(number, range, key, clamped)
      return number if range.cover?(number)

      clamped << key
      number.clamp(range.min, range.max)
    end

    def self.fit_line(text, limit, key, clamped)
      return text if text.length <= limit

      clamped << key
      text.first(limit).strip
    end

    # Whole lines, as many as the limit takes (the text is the lines joined by a line break).
    def self.fit_lines(lines, limit, key, clamped)
      kept = []
      size = 0
      lines.each do |line|
        size += line.length + (kept.empty? ? 0 : 1)
        break if size > limit

        kept << line
      end
      if kept.size < lines.size
        clamped << key
        kept = [ lines.first.first(limit) ] if kept.empty?
      end

      kept.join("\n")
    end
  end
end
