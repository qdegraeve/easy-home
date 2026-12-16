module RecipeImport
  # A recipe pasted as text (a message, a note, Markdown, a table), cut into the fields of a Recipe by rules, without
  # any AI: the person reads the result next to the original and corrects it (docs/conception/cuisine.md, § 7).
  #
  # - A Markdown table: the quantity cell comes first; the header and the separator rows are dropped. Markdown marks,
  #   bullets and numbers are removed.
  # - Blocks are separated by blank lines. A line that looks like a title ("Ingrédients", "Étapes", "Préparation",
  #   "Instructions", "La recette", "Ingredients", "Method", "Directions") starts that part; the parenthesis of the
  #   "Ingrédients" title, the other titled parts and the "Label : text" lines (Conservation, Astuce) are "À savoir".
  # - The first title line is the name ("pour 6" removed: 6 is the number of people).
  # - Without titles, each block is guessed: short lines that look like ingredients are the ingredients, sentences are
  #   the steps; a long sentence among the ingredients starts the steps.
  module TextTranscription
    # What is read of what was pasted: a huge text cannot make the server chew.
    INPUT_LIMIT = 50_000
    # A quantity, or what stands for one, at the start of a line.
    QUANTITY = /\A(?:\d|½|¼|¾|une?\s|quelques\s|du\s|de la\s|des\s|sel\b|poivre\b)/i
    INGREDIENTS_TITLE = /\Aingr[ée]dients?\b/i
    STEPS_TITLE = /\A(?:[ée]tapes?|pr[ée]paration|instructions|la recette|recette|method|directions|steps)\s*:?\z/i
    # "Conservation : 3 jours", "Astuce : …"
    LABEL = /\A[A-ZÉÀ][\wéèêàç' ]{2,24}\s?:\s+\S/
    # "Étape 2 : Mélange"
    STEP_LABEL = /\A(?:[ée]tape|step)\s*\d+\s*(?:[:.)-]\s*|\z)/i
    TABLE_ROW = /\A\s*\|/
    TABLE_SEPARATOR = /\A\s*\|?[\s:|-]+\z/
    SERVINGS_IN_NAME = /\s+(?:pour|serves)\s+\d+.*\z/i
    SERVINGS = /(?:pour\s+(\d+)\s*(?:personnes?|parts?|pers\.?|portions?)|serves\s+(\d+))\b/i
    ONLY_SERVINGS = /\A(?:pour|serves)\s+\d+\s*(?:personnes?|parts?|pers\.?|portions?)?\z/i
    SUBTITLE = /\A(?:pour|for)\s/i
    # The titles of what is good to know, whatever follows them.
    NOTES_TITLE = /\A(?:astuces?|conseils?|notes?|remarques?|conservation|à savoir|variantes?|tips?)\b/i
    NOTES_TITLE_ALONE = /\A(?:astuces?|conseils?|notes?|remarques?|conservation|à savoir|variantes?|tips?)\s*:?\z/i
    # "Pour la pâte :" among the ingredients: a part of them, not something to buy.
    INGREDIENTS_SUBTITLE = /\A(?:pour|for)\s[^.\d]{1,40}:\z/i
    # "Ingrédients : farine, œufs, lait"
    INLINE_INGREDIENTS = /\Aingr[ée]dients?\s*:\s*(\S.*)\z/i
    # Emoji and symbols in front of a line ("🥣 Ingrédients", "✅ 200 g farine").
    LEADING_SYMBOLS = /\A[\p{So}\p{Sk}\u{FE0F}\u{200D}\u{20E3}\s]+/
    LONG_SENTENCE = 70

    def self.call(text)
      clamped = []
      parts = split_into_parts(rows_of(text.to_s.first(INPUT_LIMIT)))
      attributes = {
        name: parts[:name],
        ingredients: Limits.fit_lines(parts[:ingredients], Recipe::INGREDIENTS_MAX, :ingredients, clamped),
        steps: Limits.fit_lines(parts[:steps], Recipe::STEPS_MAX, :steps, clamped),
        good_to_know: Limits.fit_lines(
          parts[:good_to_know].join("\n\n").split("\n"),
          Recipe::GOOD_TO_KNOW_MAX,
          :good_to_know,
          clamped
        )
      }
      servings = servings_in(text.to_s.first(INPUT_LIMIT), parts[:name_servings])
      attributes[:servings] = Limits.clamp(servings, Recipe::SERVINGS_RANGE, :servings, clamped) if servings

      Transcription.new(
        attributes:,
        clamped: clamped.uniq,
        good_to_know_count: parts[:good_to_know].size,
        origin: :text
      )
    end

    # The lines of the text, one Markdown table row becoming one line ("200 g farine"), the table header and its
    # separator row dropped.
    def self.rows_of(text)
      cleaned = text.delete("\r").gsub(PlainText::INVISIBLE, "").gsub(/[[:cntrl:]&&[^\n]]/, " ")
      cleaned = cleaned.tr("\u00A0\u202F", "  ") # "Astuce : …" typed on a phone or copied from a French site
      lines = cleaned.split("\n")
      lines.each_with_index.filter_map do |line, index|
        next line unless line.match?(TABLE_ROW)
        next if line.match?(TABLE_SEPARATOR)
        next if lines[index + 1]&.match?(TABLE_SEPARATOR) && lines[index + 1].match?(TABLE_ROW)

        table_row(line)
      end
    end

    # "| Farine | 200 g |" and "| 200 g | farine |" both give "200 g farine".
    def self.table_row(line)
      cells = line.split("|").map(&:strip).compact_blank
      cells = [ cells[1], cells[0].downcase ] if cells.size == 2 && cells[1].match?(/\A[\d½¼¾]/)
      cells.join(" ")
    end

    def self.clean_line(line)
      without_marks = line.gsub(/\*\*|__/, "").sub(/\A#+\s*/, "").sub(LEADING_SYMBOLS, "")
      without_bullet = without_marks.sub(/\A\s*(?:[-*•–]|\d+[.)])\s+/, "")
      without_bullet.sub(STEP_LABEL, "").strip
    end

    def self.heading_like?(line)
      line.length < 60 && !line.match?(/[.!?:]\z/) && !line.match?(QUANTITY) && !line.match?(LABEL)
    end

    # "Un classique facile." starts like a quantity but is a sentence: it ends with a full stop and has no number, or
    # more than four words ("1 pincée de sel." stays an ingredient).
    def self.ingredient_like?(line)
      sentence = line.match?(/[.!?]\z/) && (line.split.size > 4 || !line.match?(/\A[\d½¼¾]/))
      (line.match?(QUANTITY) && !sentence) || (line.length < 45 && !line.match?(/[.!?]\z/))
    end

    # Blocks are separated by blank lines, and a known title ("Ingrédients", "Préparation") starts a block even without
    # a blank line before it (a text pasted from a chat often has none).
    def self.blocks_of(rows)
      blocks = rows.join("\n").split(/\n\s*\n/).map do |block|
        block.split("\n").map { |line| clean_line(line) }.compact_blank
      end
      blocks.compact_blank.flat_map do |lines|
        lines.each_with_index.slice_before { |line, index| index.positive? && known_title?(line) }
          .map { |part| part.map(&:first) }
      end
    end

    def self.known_title?(line)
      line.length < 60 && (line.match?(INGREDIENTS_TITLE) || line.match?(STEPS_TITLE) || line.match?(NOTES_TITLE_ALONE))
    end

    def self.split_into_parts(rows)
      parts = { name: "", name_servings: nil, ingredients: [], steps: [], good_to_know: [] }
      state = { section: nil, title: nil, first: true }
      blocks = blocks_of(rows)
      blocks.each_with_index { |lines, index| read_block(lines, blocks[index + 1], parts, state) }
      flush_title(parts, state)
      parts[:good_to_know] = parts[:good_to_know].compact_blank
      parts
    end

    def self.read_block(block, next_block, parts, state)
      head = block.first
      heading = heading_like?(head) || head.match?(INGREDIENTS_TITLE) || head.match?(STEPS_TITLE)
      lines = block

      if heading && head.match?(INGREDIENTS_TITLE)
        flush_title(parts, state)
        state[:section] = :ingredients
        aside = head[/\(([^)]+)\)/, 1]
        parts[:good_to_know] << upcase_first(aside) if aside && !aside.match?(ONLY_SERVINGS)
        inline = head[INLINE_INGREDIENTS, 1]
        lines = (inline ? inline.split(/\s*[,;]\s*/) : []) + block.drop(1)
      elsif head.match?(NOTES_TITLE_ALONE) && block.size > 1
        flush_title(parts, state)
        state[:section] = :good_to_know
        state[:title] = head.delete_suffix(":").strip
        lines = block.drop(1)
      elsif heading && head.match?(STEPS_TITLE)
        flush_title(parts, state)
        state[:section] = :steps
        lines = block.drop(1)
      elsif heading && state[:first] && state[:section].nil?
        parts[:name] = head.sub(SERVINGS_IN_NAME, "")
        parts[:name_servings] = head[/\s(?:pour|serves)\s+(\d+)/i, 1]&.to_i
        lines = block.drop(1)
      elsif heading && block.size == 1 && head.match?(SUBTITLE) && ingredients_part?(next_block, parts, state)
        state[:section] = :ingredients # "Pour la pâte": a part of the ingredients, not of "À savoir"
        lines = []
      elsif heading && block.size == 1 && titles_a_part?(head, next_block, parts, state)
        flush_title(parts, state)
        state[:section] = :good_to_know
        state[:title] = head
        lines = []
      end
      state[:first] = false

      if state[:section] == :good_to_know && state[:title] && lines.any?
        parts[:good_to_know] << "#{state[:title]} :\n#{lines.join("\n")}"
        state[:title] = nil
        return
      end

      if state[:section] == :ingredients && lines.any? && lines.none? { |line| ingredient_like?(line) }
        state[:section] = :steps
      end
      guess = guess_section(lines, parts)
      lines.each { |line| place_line(line, guess, parts, state) }
    end

    # A short line alone is the title of a part of "À savoir" ("Astuce", or "Rappel pour ton robot" when several lines
    # or a sentence after the ingredients follow it): steps or ingredients separated by blank lines ("Préchauffe le
    # four", "Enfourne") stay what they are.
    def self.titles_a_part?(head, next_block, parts, state)
      return true if head.match?(NOTES_TITLE)
      return false if next_block.blank? || known_title?(next_block.first)

      in_ingredients = state[:section] == :ingredients || (state[:section].nil? && parts[:steps].empty?)
      next_block.size > 1 || (in_ingredients && next_block.none? { |line| ingredient_like?(line) })
    end

    def self.ingredients_part?(next_block, parts, state)
      state[:section] == :ingredients || (parts[:steps].empty? && next_block.to_a.first.to_s.match?(QUANTITY))
    end

    # A title of "À savoir" that no line followed is kept as it is, not lost.
    def self.flush_title(parts, state)
      parts[:good_to_know] << state[:title] if state[:title]
      state[:title] = nil
    end

    # Without a title: ingredients if the block starts with a quantity or most lines look like ingredients, and there
    # are none yet; steps once there are; else something to know (an introduction).
    def self.guess_section(lines, parts)
      mostly_ingredients = lines.count { |line| ingredient_like?(line) } >= lines.size * 0.6
      starts_with_quantity = lines.first.to_s.match?(QUANTITY) && ingredient_like?(lines.first)
      if parts[:ingredients].empty? && (mostly_ingredients || starts_with_quantity)
        :ingredients
      elsif parts[:ingredients].any?
        :steps
      else
        :good_to_know
      end
    end

    def self.place_line(line, guess, parts, state)
      return if line.match?(ONLY_SERVINGS) # "Pour 6 personnes": read as the number of people
      return if line.match?(INGREDIENTS_SUBTITLE) && state[:section] == :ingredients

      if line.match?(LABEL) && state[:section] != :ingredients
        flush_title(parts, state)
        parts[:good_to_know] << line
        return
      end

      target = state[:section] == :good_to_know ? :good_to_know : (state[:section] || guess)
      if target == :ingredients && line.length > LONG_SENTENCE && line.match?(/[.!]\z/)
        state[:section] = :steps
        target = :steps
      end
      parts[target] << line
    end

    def self.servings_in(text, from_name)
      return from_name if from_name&.positive?

      match = SERVINGS.match(text)
      number = match ? (match[1] || match[2]).to_i : 0
      number if number.positive?
    end

    def self.upcase_first(text)
      "#{text[0].upcase}#{text[1..]}"
    end

    private_class_method(
      :rows_of,
      :table_row,
      :clean_line,
      :heading_like?,
      :ingredient_like?,
      :blocks_of,
      :known_title?,
      :titles_a_part?,
      :ingredients_part?,
      :flush_title,
      :split_into_parts,
      :read_block,
      :guess_section,
      :place_line,
      :servings_in,
      :upcase_first
    )
  end
end
