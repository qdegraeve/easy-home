require "rails_helper"

RSpec.describe Recipes::IngredientLine do
  def parse(text)
    described_class.parse(text)
  end

  def read(text)
    line = parse(text)
    [ line.quantity, line.unit&.key, line.name ]
  end

  describe ".parse" do
    {
      "6 saucisses" => [ 6, nil, "saucisses" ],
      "400 g de riz" => [ 400, "g", "riz" ],
      "400g de riz" => [ 400, "g", "riz" ],
      "400 g riz" => [ 400, "g", "riz" ],
      "1,5 kg de farine" => [ Rational(3, 2), "kg", "farine" ],
      "1.5 kg de farine" => [ Rational(3, 2), "kg", "farine" ],
      "1/2 citron" => [ Rational(1, 2), nil, "citron" ],
      "½ citron" => [ Rational(1, 2), nil, "citron" ],
      "¾ l de lait" => [ Rational(3, 4), "l", "lait" ],
      "⅓ tasse de sucre" => [ Rational(1, 3), "cup", "sucre" ],
      "⅔ tasse de sucre" => [ Rational(2, 3), "cup", "sucre" ],
      "1 1/2 verre de lait" => [ Rational(3, 2), "glass", "lait" ],
      "1½ verre de lait" => [ Rational(3, 2), "glass", "lait" ],
      "2 ½ tasses de lait" => [ Rational(5, 2), "cup", "lait" ],
      "4 gousses d'ail" => [ 4, "clove", "ail" ],
      "4 gousses d’ail" => [ 4, "clove", "ail" ],
      "1 gingembre" => [ 1, nil, "gingembre" ],
      "2 litchis" => [ 2, nil, "litchis" ],
      "2 grammes de safran" => [ 2, "g", "safran" ],
      "3 gr. de sel" => [ 3, "g", "sel" ],
      "400 g. de riz" => [ 400, "g", "riz" ],
      "20 cl de crème" => [ 20, "cl", "crème" ],
      "2 dl de lait" => [ 2, "dl", "lait" ],
      "500 mg de sel" => [ 500, "mg", "sel" ],
      "50 ML de lait" => [ 50, "ml", "lait" ],
      "2 L d'eau" => [ 2, "l", "eau" ],
      "2 litres d'eau" => [ 2, "l", "eau" ],
      "2 KG de pommes" => [ 2, "kg", "pommes" ],
      "1 c. à café de sel" => [ 1, "coffee_spoon", "sel" ],
      "1 c. à c. de sel" => [ 1, "coffee_spoon", "sel" ],
      "1 cc de sel" => [ 1, "coffee_spoon", "sel" ],
      "2 cuillères à café de sel" => [ 2, "coffee_spoon", "sel" ],
      "2 c. à soupe d'huile" => [ 2, "soup_spoon", "huile" ],
      "2 c. à s. d'huile" => [ 2, "soup_spoon", "huile" ],
      "2 C. À SOUPE d'huile" => [ 2, "soup_spoon", "huile" ],
      "2 cs d'huile" => [ 2, "soup_spoon", "huile" ],
      "2 cuillères à soupe de sucre" => [ 2, "soup_spoon", "sucre" ],
      "2 cuillères de sucre" => [ 2, "spoon", "sucre" ],
      "1 pincée de sel" => [ 1, "pinch", "sel" ],
      "2 pincées de sel" => [ 2, "pinch", "sel" ],
      "1 sachet de sucre vanillé" => [ 1, "sachet", "sucre vanillé" ],
      "2 branches de céleri" => [ 2, "sprig", "céleri" ],
      "1 bouquet de persil" => [ 1, "bunch", "persil" ],
      "4 tranches de jambon" => [ 4, "slice", "jambon" ],
      "1 boîte de tomates" => [ 1, "tin", "tomates" ],
      "1 boite de tomates" => [ 1, "tin", "tomates" ],
      "1 verre de lait" => [ 1, "glass", "lait" ],
      "2 tasses de farine" => [ 2, "cup", "farine" ],
      "3 brins de thym" => [ 3, "stalk", "thym" ],
      "6 feuilles de basilic" => [ 6, "leaf", "basilic" ],
      "  400   g   de   riz  " => [ 400, "g", "riz" ],
      "une pincée de sel" => [ 1, "pinch", "sel" ],
      "Un verre de lait" => [ 1, "glass", "lait" ],
      "2 gousses d'ail hachées" => [ 2, "clove", "ail hachées" ],
      "2 de pommes" => [ 2, nil, "pommes" ],
      "¼ de chou" => [ Rational(1, 4), nil, "chou" ],
      "1/4 de litre de lait" => [ Rational(1, 4), "l", "lait" ],
      "1/2 litre de lait" => [ Rational(1, 2), "l", "lait" ],
      "1 000 g de farine" => [ 1000, "g", "farine" ],
      "1 250 g de farine" => [ 1250, "g", "farine" ],
      "1 000,5 g de farine" => [ Rational(2001, 2), "g", "farine" ],
      "1 000g de farine" => [ 1000, "g", "farine" ],
      "2 000 000 g de sel" => [ 2_000_000, "g", "sel" ],
      "3 kilos de pommes" => [ 3, "kg", "pommes" ],
      "1 c.à.s. de sucre" => [ 1, "soup_spoon", "sucre" ],
      "1 c.à.s de sucre" => [ 1, "soup_spoon", "sucre" ],
      "1 càs de sucre" => [ 1, "soup_spoon", "sucre" ],
      "1 cuil. à soupe d'huile" => [ 1, "soup_spoon", "huile" ],
      "1 cuill. à soupe d'huile" => [ 1, "soup_spoon", "huile" ],
      "1 c.à.c. de sel" => [ 1, "coffee_spoon", "sel" ],
      "1 c.à.c de sel" => [ 1, "coffee_spoon", "sel" ],
      "1 càc de sel" => [ 1, "coffee_spoon", "sel" ],
      "1 cuil. à café de sel" => [ 1, "coffee_spoon", "sel" ],
      "1 cuill. à café de sel" => [ 1, "coffee_spoon", "sel" ],
      "3 c. à soupe rases de sucre" => [ 3, "soup_spoon", "sucre" ],
      "1 c. à café rase de sel" => [ 1, "coffee_spoon", "sel" ],
      "2 c. à soupe bombées de miel" => [ 2, "soup_spoon", "miel" ],
      "1 bouquet garni" => [ 1, nil, "bouquet garni" ],
      "2 feuilles de gélatine" => [ 2, "leaf", "gélatine" ],
      "2 feuilles gélatine" => [ 2, nil, "feuilles gélatine" ],
      "1 brin de thym" => [ 1, "stalk", "thym" ],
      "1 branche de céleri" => [ 1, "sprig", "céleri" ],
      "2 verres d'eau" => [ 2, "glass", "eau" ],
      "1 tasse de lait" => [ 1, "cup", "lait" ],
      "1 boîte de maïs" => [ 1, "tin", "maïs" ],
      "1 tranche de pain" => [ 1, "slice", "pain" ],
      "1 sachet de levure" => [ 1, "sachet", "levure" ],
      "1 sachet levure" => [ 1, nil, "sachet levure" ]
    }.each do |text, expected|
      it "reads #{text.inspect}" do
        expect(read(text)).to eq(expected)
      end
    end

    it "keeps the text as typed, blanks squeezed" do
      expect(parse("  400  g de riz ").text).to eq("400 g de riz")
    end

    {
      "1 kg 500 de pommes de terre" => "a digit left after the unit",
      "1 kg 500 g de pommes de terre" => "a digit left after the unit, again",
      "2 4 pommes" => "a digit left after the quantity",
      "3 c. à soupe 2 de sucre" => "a digit left after the spoon",
      "une tasse sucre" => "une before a unit that needs its connector",
      "c.à.s." => "a unit alone",
      "sel, poivre" => "no quantity",
      "du gingembre" => "no quantity",
      "un peu de crème" => "un before something that is not a unit",
      "une courgette" => "une before something that is not a unit",
      "2 à 3 carottes" => "a range",
      "2-3 carottes" => "a range, dashed",
      "2 - 3 carottes" => "a range, dashed and spaced",
      "2 ou 3 carottes" => "an alternative",
      "100 à 150 g de farine" => "a range of weights",
      "100 g à 150 g de farine" => "a range after the unit",
      "7-up" => "a number glued to something that is not a unit",
      "3avocats" => "a number glued to a word",
      "400 g" => "a unit without name",
      "400 g de" => "a unit with a lonely connector",
      "3" => "a number alone",
      "1/0 citron" => "a fraction by zero",
      "1 1/0 citron" => "a mixed fraction by zero",
      "0 citron" => "a zero quantity",
      "0,0 g de sel" => "a zero decimal",
      "" => "a blank line"
    }.each do |text, why|
      it "does not read a quantity in #{text.inspect} (#{why}): it stays as typed" do
        line = parse(text)

        expect(line).not_to be_scalable
        expect([ line.quantity, line.unit ]).to eq([ nil, nil ])
        expect(line.name).to eq(text.squish)
        expect(line.scaled(Rational(3, 1)).to_s).to eq(text.squish)
        expect(line.scaled(Rational(3, 1))).not_to be_rounded
        expect(line.scaled(Rational(3, 1)).quantity_text).to be_nil
      end
    end
  end

  describe "#key" do
    it "is the key of the name, to be compared with the shopping list" do
      expect(parse("2 Tomates").key).to eq(Shopping::NameKey.call("tomate"))
      expect(parse("sel, poivre").key).to eq(Shopping::NameKey.call("sel, poivre"))
    end
  end

  describe "#scaled" do
    def scaled(text, ratio = 1)
      parse(text).scaled(Rational(ratio))
    end

    def shown(text, ratio = 1)
      line = scaled(text, ratio)
      [ line.quantity_text, line.rounded? ]
    end

    describe "pieces, spoons, pinches and the like: to the half up to 3, to the unit above" do
      {
        # [ line, ratio, shown, rounded ]
        [ "6 saucisses", 1 ] => [ "6", false ],
        [ "6 saucisses", Rational(3, 2) ] => [ "9", false ],
        [ "2 oignons", Rational(3, 4) ] => [ "1,5", false ],
        [ "2 oignons", Rational(1, 2) ] => [ "1", false ],
        [ "1 citron", Rational(1, 4) ] => [ "0,5", true ],
        [ "1 citron", Rational(1, 100) ] => [ "0,5", true ],
        [ "1/4 citron", 1 ] => [ "0,5", true ],
        [ "1/2 citron", 1 ] => [ "0,5", false ],
        [ "1 citron", Rational(5, 2) ] => [ "2,5", false ],
        [ "1 citron", Rational(9, 4) ] => [ "2,5", true ],
        [ "1 citron", Rational(11, 4) ] => [ "3", true ],
        [ "1 citron", 3 ] => [ "3", false ],
        [ "1 citron", Rational(13, 4) ] => [ "3", true ],
        [ "1 citron", Rational(7, 2) ] => [ "4", true ],
        [ "1 citron", Rational(15, 4) ] => [ "4", true ],
        [ "1 citron", Rational(9, 2) ] => [ "5", true ],
        [ "1 citron", Rational(83, 10) ] => [ "8", true ],
        [ "3 œufs", Rational(2, 3) ] => [ "2", false ],
        [ "1 1/2 verre de lait", 1 ] => [ "1,5 verres", false ],
        [ "1 c. à soupe d'huile", Rational(1, 2) ] => [ "0,5 c. à soupe", false ],
        [ "2 c. à soupe d'huile", 3 ] => [ "6 c. à soupe", false ],
        [ "2 c. à café de sel", Rational(1, 8) ] => [ "0,5 c. à café", true ],
        [ "4 gousses d'ail", Rational(1, 4) ] => [ "1 gousse", false ],
        [ "4 gousses d'ail", Rational(3, 8) ] => [ "1,5 gousses", false ],
        [ "4 gousses d'ail", Rational(1, 2) ] => [ "2 gousses", false ],
        [ "1 pincée de sel", 2 ] => [ "2 pincées", false ],
        [ "1 pincée de sel", Rational(1, 2) ] => [ "0,5 pincée", false ],
        [ "2 pincées de sel", Rational(1, 2) ] => [ "1 pincée", false ],
        [ "1 sachet de sucre vanillé", 3 ] => [ "3 sachets", false ],
        [ "4 tranches de jambon", Rational(1, 2) ] => [ "2 tranches", false ],
        [ "2 boîtes de tomates", Rational(1, 2) ] => [ "1 boîte", false ],
        [ "1 bouquet de persil", Rational(5, 2) ] => [ "2,5 bouquets", false ],
        [ "1 verre de lait", 2 ] => [ "2 verres", false ],
        [ "1 tasse de farine", 2 ] => [ "2 tasses", false ],
        [ "2 cuillères de sucre", 2 ] => [ "4 cuillères", false ],
        [ "1 brin de thym", 2 ] => [ "2 brins", false ],
        [ "1 feuille de laurier", 4 ] => [ "4 feuilles", false ],
        [ "3 branches de céleri", Rational(1, 3) ] => [ "1 branche", false ]
      }.each do |(text, ratio), (quantity, rounded)|
        it "shows #{text.inspect} times #{ratio} as #{quantity.inspect}#{' (rounded)' if rounded}" do
          expect(shown(text, ratio)).to eq([ quantity, rounded ])
        end
      end
    end

    describe "weights and volumes: to the unit, to 5 from 50, in the bigger unit from 1 000" do
      {
        [ "400 g de riz", 1 ] => [ "400 g", false ],
        [ "400 g de riz", Rational(3, 2) ] => [ "600 g", false ],
        [ "250 g de farine", Rational(3, 2) ] => [ "375 g", false ],
        [ "250 g de farine", Rational(5, 4) ] => [ "315 g", true ],
        [ "100 g de beurre", Rational(1, 3) ] => [ "33 g", true ],
        [ "125 g de sucre", Rational(1, 2) ] => [ "65 g", true ],
        [ "200 g de farine", Rational(1, 4) ] => [ "50 g", false ],
        [ "200 g de farine", Rational(1, 5) ] => [ "40 g", false ],
        [ "230 g de farine", Rational(1, 5) ] => [ "46 g", false ],
        [ "233 g de farine", Rational(1, 5) ] => [ "47 g", true ],
        [ "249 g de farine", Rational(1, 5) ] => [ "50 g", true ],
        [ "100 g de farine", Rational(1, 100) ] => [ "1 g", false ],
        [ "10 g de farine", Rational(1, 100) ] => [ "1 g", true ],
        [ "1 g de safran", Rational(1, 4) ] => [ "1 g", true ],
        [ "400 g de riz", Rational(5, 2) ] => [ "1 kg", false ],
        [ "400 g de riz", Rational(13, 4) ] => [ "1,3 kg", false ],
        [ "450 g de riz", 3 ] => [ "1,4 kg", true ],
        [ "250 g de riz", 4 ] => [ "1 kg", false ],
        [ "333 g de riz", 3 ] => [ "1 kg", true ],
        [ "999 g de riz", 1 ] => [ "1 kg", true ],
        [ "990 g de riz", 1 ] => [ "990 g", false ],
        [ "1,5 kg de farine", 1 ] => [ "1,5 kg", false ],
        [ "1,5 kg de farine", Rational(1, 2) ] => [ "750 g", false ],
        [ "1 kg de farine", Rational(1, 3) ] => [ "335 g", true ],
        [ "2 kg de pommes", 2 ] => [ "4 kg", false ],
        [ "1 kg de pommes", Rational(5, 2) ] => [ "2,5 kg", false ],
        [ "1 kg de pommes", Rational(7, 3) ] => [ "2,3 kg", true ],
        [ "2 mg de sel", 2 ] => [ "4 mg", false ],
        [ "2000 mg de sel", 1 ] => [ "2000 mg", false ],
        [ "20 cl de crème", 2 ] => [ "40 cl", false ],
        [ "20 cl de crème", Rational(5, 2) ] => [ "50 cl", false ],
        [ "20 cl de crème", Rational(13, 4) ] => [ "65 cl", false ],
        [ "25 cl de crème", 4 ] => [ "1 l", false ],
        [ "25 cl de crème", 5 ] => [ "1,3 l", true ],
        [ "25 cl de crème", Rational(1, 2) ] => [ "13 cl", true ],
        [ "99 cl de crème", 1 ] => [ "1 l", true ],
        [ "95 cl de crème", 1 ] => [ "95 cl", false ],
        [ "50 cl de lait", 3 ] => [ "1,5 l", false ],
        [ "2 dl de lait", 2 ] => [ "4 dl", false ],
        [ "150 ml de lait", 1 ] => [ "150 ml", false ],
        [ "150 ml de lait", Rational(2, 3) ] => [ "100 ml", false ],
        [ "150 ml de lait", Rational(7, 3) ] => [ "350 ml", false ],
        [ "400ml de lait", 3 ] => [ "1,2 l", false ],
        [ "1 l de lait", 1 ] => [ "1 l", false ],
        [ "1 l de lait", Rational(1, 2) ] => [ "500 ml", false ],
        [ "1 l de lait", Rational(3, 2) ] => [ "1,5 l", false ],
        [ "2 L d'eau", Rational(1, 8) ] => [ "250 ml", false ],
        [ "1,25 l d'eau", 1 ] => [ "1,3 l", true ]
      }.each do |(text, ratio), (quantity, rounded)|
        it "shows #{text.inspect} times #{ratio} as #{quantity.inspect}#{' (rounded)' if rounded}" do
          expect(shown(text, ratio)).to eq([ quantity, rounded ])
        end
      end
    end

    it "keeps the connector as typed and the name untouched, with no plural of the noun" do
      expect(scaled("2 c. à soupe d'huile", 2).to_s).to eq("4 c. à soupe d'huile")
      expect(scaled("400 g de riz", 2).to_s).to eq("800 g de riz")
      expect(scaled("400 g riz", 2).to_s).to eq("800 g riz")
      expect(scaled("1 oignon", 3).to_s).to eq("3 oignon")
      expect(scaled("1 gousse d'ail", 3).to_s).to eq("3 gousses d'ail")
      expect(scaled("400 g de riz", 2).label).to eq("de riz")
      expect(scaled("400 g de riz", 2).name).to eq("riz")
    end

    it "writes the units in one way, whatever the spelling typed" do
      expect(scaled("2 cuillères à soupe de sucre").quantity_text).to eq("2 c. à soupe")
      expect(scaled("1 cuillère à café de sel").quantity_text).to eq("1 c. à café")
      expect(scaled("3 kilos de pommes").quantity_text).to eq("3 kg")
      expect(scaled("2 litres d'eau").quantity_text).to eq("2 l")
    end

    it "keeps the qualifier of a spoon with the quantity, in agreement with it" do
      expect(scaled("3 c. à soupe rases de sucre").to_s).to eq("3 c. à soupe rases de sucre")
      expect(scaled("3 c. à soupe rases de sucre", Rational(1, 3)).to_s).to eq("1 c. à soupe rase de sucre")
      expect(scaled("1 c. à café bombée de sel", 2).to_s).to eq("2 c. à café bombées de sel")
    end

    it "scales a quantity with a space between thousands and a fraction of a liter" do
      expect(scaled("1 000 g de farine", Rational(1, 2)).to_s).to eq("500 g de farine")
      expect(scaled("1 000 g de farine", Rational(3, 2)).to_s).to eq("1,5 kg de farine")
      expect(scaled("1/4 de litre de lait", 2).to_s).to eq("500 ml de lait")
      expect(scaled("¼ de chou", 2).to_s).to eq("0,5 de chou")
    end

    it "does not change a line without a readable quantity" do
      scaled = parse("sel, poivre").scaled(Rational(5, 2))

      expect(scaled.to_s).to eq("sel, poivre")
      expect(scaled.quantity_text).to be_nil
      expect(scaled).not_to be_rounded
    end

    it "does not scale a range, it is shown as typed" do
      expect(scaled("2 à 3 carottes", 4).to_s).to eq("2 à 3 carottes")
    end
  end
end
