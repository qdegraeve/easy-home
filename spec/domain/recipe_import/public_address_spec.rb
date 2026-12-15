require "rails_helper"

RSpec.describe RecipeImport::PublicAddress do
  def public?(address)
    described_class.public?(address)
  end

  describe "IPv4" do
    it "accepts public addresses, edges of the refused ranges included" do
      [
        "8.8.8.8", "93.184.216.34", "1.1.1.1", "11.0.0.1", "100.63.255.255", "100.128.0.0", "126.255.255.255",
        "128.0.0.1", "169.253.255.255", "169.255.0.0", "172.15.255.255", "172.32.0.0", "192.0.1.1", "192.169.0.1",
        "198.17.255.255", "198.20.0.0", "223.255.255.255"
      ].each { |address| expect(public?(address)).to be(true), address }
    end

    {
      "this network" => [ "0.0.0.0", "0.1.2.3", "0.255.255.255" ],
      "private 10/8" => [ "10.0.0.0", "10.255.255.255" ],
      "CGNAT" => [ "100.64.0.0", "100.100.100.100", "100.127.255.255" ],
      "loopback" => [ "127.0.0.1", "127.255.255.254" ],
      "link-local, the metadata of a host" => [ "169.254.0.0", "169.254.169.254", "169.254.255.255" ],
      "private 172.16/12" => [ "172.16.0.0", "172.31.255.255" ],
      "IETF protocol assignments" => [ "192.0.0.1", "192.0.0.255" ],
      "documentation" => [ "192.0.2.1", "198.51.100.7", "203.0.113.9" ],
      "6to4 relays" => [ "192.88.99.1" ],
      "private 192.168/16" => [ "192.168.0.1", "192.168.255.255" ],
      "benchmarking" => [ "198.18.0.0", "198.19.255.255" ],
      "multicast" => [ "224.0.0.1", "239.255.255.255" ],
      "reserved and broadcast" => [ "240.0.0.0", "250.1.1.1", "255.255.255.255" ]
    }.each do |name, addresses|
      it "refuses #{name}" do
        addresses.each { |address| expect(public?(address)).to be(false), address }
      end
    end
  end

  describe "IPv6" do
    it "accepts global unicast addresses" do
      [
        "2606:4700:4700::1111", "2a00:1450:4007:80f::200e", "2001:4860:4860::8888", "2400:cb00::1",
        "2606:4700:4700:0:0:0:0:1111", "2606:4700:4700::1111".upcase
      ].each { |address| expect(public?(address)).to be(true), address }
    end

    it "refuses the unspecified address and the loopback, in every written form" do
      [ "::", "::1", "0:0:0:0:0:0:0:1", "0000:0000:0000:0000:0000:0000:0000:0001", "[::1]" ].each do |address|
        expect(public?(address)).to be(false), address
      end
    end

    it "refuses unique local, link-local, multicast and the blocks that are not global unicast" do
      [
        "fc00::1", "fd12:3456:789a::1", "fdff:ffff:ffff:ffff:ffff:ffff:ffff:ffff", "fe80::1", "fe80::1%eth0",
        "febf::1", "ff02::1", "ff05::1:3", "ff0e::1", "100::1", "4000::1", "8000::1", "e000::1"
      ].each { |address| expect(public?(address)).to be(false), address }
    end

    it "refuses documentation, protocol assignments (Teredo included) and the IPv4-compatible block" do
      [ "2001:db8::1", "2001:0db8:ffff::1", "2001::1", "2001:1::1", "2001:1ff::1", "3fff::1", "::8.8.8.8", "::808:808" ]
        .each { |address| expect(public?(address)).to be(false), address }
    end

    describe "an IPv4 inside an IPv6 address" do
      it "is checked as an IPv4 when mapped" do
        expect(public?("::ffff:8.8.8.8")).to be(true)
        expect(public?("::ffff:808:808")).to be(true)
        [ "::ffff:127.0.0.1", "::ffff:7f00:1", "::FFFF:10.1.2.3", "::ffff:169.254.169.254", "::ffff:a9fe:a9fe",
          "::ffff:192.168.1.1", "0:0:0:0:0:ffff:7f00:1", "::ffff:0.0.0.0", "::ffff:255.255.255.255" ].each do |address|
          expect(public?(address)).to be(false), address
        end
      end

      it "is checked as an IPv4 when NAT64" do
        expect(public?("64:ff9b::8.8.8.8")).to be(true)
        expect(public?("64:ff9b::808:808")).to be(true)
        [ "64:ff9b::127.0.0.1", "64:ff9b::7f00:1", "64:ff9b::a9fe:a9fe", "64:ff9b::10.0.0.1", "64:ff9b::c0a8:1" ]
          .each { |address| expect(public?(address)).to be(false), address }
      end

      it "refuses the local-use NAT64 block" do
        expect(public?("64:ff9b:1::1")).to be(false)
        expect(public?("64:ff9b:1:ffff::808:808")).to be(false)
      end

      it "is checked as an IPv4 when 6to4" do
        expect(public?("2002:808:808::1")).to be(true)
        [ "2002:7f00:1::", "2002:7f00:0001::1", "2002:a9fe:a9fe::1", "2002:0a00:0001::5", "2002:c0a8:101::1",
          "2002:ac10:1::1", "2002:0:0::1" ].each do |address|
          expect(public?(address)).to be(false), address
        end
      end
    end
  end

  it "accepts an IPAddr" do
    expect(public?(IPAddr.new("8.8.8.8"))).to be(true)
    expect(public?(IPAddr.new("127.0.0.1"))).to be(false)
  end

  it "refuses what is not an address: a name, a number written otherwise, empty or nil" do
    [ "localhost", "example.com", "", " ", nil, "999.1.1.1", "1.2.3", "0x7f.0.0.1", "2130706433", "127.1", "::g",
      "1::2::3" ].each { |address| expect(public?(address)).to be(false), address.inspect }
  end
end
