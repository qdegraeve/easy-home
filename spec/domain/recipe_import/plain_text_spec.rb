require "rails_helper"

RSpec.describe RecipeImport::PlainText do
  it "removes the tags and decodes the entities" do
    expect(described_class.line("<b>2</b> œufs &amp; <i>du</i> sucre &eacute;t&#233;")).to eq("2 œufs & du sucre été")
    expect(described_class.line("1&nbsp;kg de&#160;farine")).to eq("1 kg de farine")
  end

  it "drops the scripts and the styles with what is inside" do
    html = "Avant<script>alert(1)</script><style>p { color: red }</style> après"

    expect(described_class.line(html)).to eq("Avant après")
  end

  it "strips the tags of a field escaped twice, so that none is left to see" do
    expect(described_class.text("&lt;p&gt;Mix&lt;/p&gt;&lt;p&gt;Bake &amp;amp; serve&lt;/p&gt;")).to eq("Mix\nBake & serve")
    expect(described_class.line("&lt;script&gt;alert(1)&lt;/script&gt;ok")).to eq("ok")
    expect(described_class.line("&lt;b&gt;2&lt;/b&gt; &lt;3 eggs")).to eq("2 <3 eggs")
  end

  it "reads as empty a field nested too deep to be parsed" do
    expect(described_class.text("<div>" * 1_000 + "texte")).to eq("")
  end

  it "turns the breaks of the markup into lines" do
    expect(described_class.text("<p>Un</p><p>Deux<br>Trois</p><ul><li>Quatre</li><li>Cinq</li></ul>"))
      .to eq("Un\nDeux\nTrois\nQuatre\nCinq")
  end

  it "keeps the lines of a text and drops the blank ones" do
    expect(described_class.text("Un\r\n\r\n  Deux  \n\n")).to eq("Un\nDeux")
  end

  it "joins the lines when a single line is wanted" do
    expect(described_class.line("Un\nDeux\n\nTrois")).to eq("Un Deux Trois")
  end

  it "collapses the spaces and drops control, invisible and direction-changing characters" do
    expect(described_class.line("a \t  b\u0000c​d‮e⁦f﻿g­h")).to eq("a bcdefgh")
  end

  it "gives an empty text for anything that is not a text" do
    [ nil, 12, [ "a" ], { "a" => 1 } ].each { |value| expect(described_class.text(value)).to eq("") }
  end

  it "reads a bounded part of a huge field" do
    expect(described_class.line("a" * 200_000).length).to eq(described_class::INPUT_LIMIT)
  end
end
