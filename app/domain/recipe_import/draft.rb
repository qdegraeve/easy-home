module RecipeImport
  # A recipe read from a page, as the attributes of a Recipe (name, course, prep_minutes, cook_minutes, servings,
  # ingredients, steps, source, source_url), and the ones that had to be cut or brought back within the limits of the
  # model (keys of those attributes), for the person to check them.
  Draft = Data.define(:attributes, :clamped)
end
