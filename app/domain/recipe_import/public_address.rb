require "ipaddr"

module RecipeImport
  # Whether an IP address is a public unicast one, the only kind the server accepts to connect to when it reads the
  # page of another site (docs/conception/cuisine.md, § 7). Everything that leads to the inside is refused: loopback,
  # private and link-local networks (the metadata of a host is at 169.254.169.254), CGNAT, documentation and test
  # ranges, multicast, reserved and broadcast. An IPv4 hidden in an IPv6 address (IPv4-mapped, NAT64, 6to4) is
  # checked as the IPv4 it is. Anything that is not an address is refused.
  module PublicAddress
    IPV4_DENIED = [
      "0.0.0.0/8", "10.0.0.0/8", "100.64.0.0/10", "127.0.0.0/8", "169.254.0.0/16", "172.16.0.0/12", "192.0.0.0/24",
      "192.0.2.0/24", "192.88.99.0/24", "192.168.0.0/16", "198.18.0.0/15", "198.51.100.0/24", "203.0.113.0/24",
      "224.0.0.0/4", "240.0.0.0/4"
    ].map { |range| IPAddr.new(range) }.freeze

    # In IPv6, only the global unicast block is open (2000::/3), minus what it holds that is not public.
    IPV6_GLOBAL = IPAddr.new("2000::/3")
    IPV6_DENIED = [
      "2001::/23", "2001:db8::/32", "3fff::/20"
    ].map { |range| IPAddr.new(range) }.freeze

    IPV4_MAPPED = IPAddr.new("::ffff:0:0/96")
    IPV4_COMPATIBLE = IPAddr.new("::/96")
    NAT64 = IPAddr.new("64:ff9b::/96")
    SIX_TO_FOUR = IPAddr.new("2002::/16")

    def self.public?(address)
      ip = parse(address)
      return false unless ip

      ip.ipv4? ? public_ipv4?(ip) : public_ipv6?(ip)
    end

    def self.parse(address)
      return address if address.is_a?(IPAddr)

      IPAddr.new(address.to_s.strip.delete_prefix("[").delete_suffix("]").sub(/%.*\z/, ""))
    rescue IPAddr::Error, ArgumentError
      nil
    end

    def self.public_ipv4?(ip)
      IPV4_DENIED.none? { |range| range.include?(ip) }
    end

    def self.public_ipv6?(ip)
      return public_ipv4?(embedded_ipv4(ip.to_i & 0xffffffff)) if IPV4_MAPPED.include?(ip) || NAT64.include?(ip)
      return public_ipv4?(embedded_ipv4((ip.to_i >> 80) & 0xffffffff)) if SIX_TO_FOUR.include?(ip)
      return false if IPV4_COMPATIBLE.include?(ip)

      IPV6_GLOBAL.include?(ip) && IPV6_DENIED.none? { |range| range.include?(ip) }
    end

    def self.embedded_ipv4(integer)
      IPAddr.new(integer, Socket::AF_INET)
    end

    private_class_method :parse, :public_ipv4?, :public_ipv6?, :embedded_ipv4
  end
end
