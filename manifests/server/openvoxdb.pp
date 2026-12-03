# @summary OpenVoxDB integration
#
# This class relies on the puppet/openvoxdb and essentially wraps
# openvoxdb::master::config with the proper resource chaining.
#
# Note that this doesn't manage the server itself.
#
# @example simple OpenVoxDB Setup
#   class { 'puppet':
#     server              => true,
#     server_reports      => 'puppetdb,foreman',
#     server_storeconfigs => true,
#   }
#   class { 'puppet::server::openvoxdb':
#     server => 'mypuppetdb.example.com',
#   }
#
# @param server
#   The OpenVoxDB server
#
# @param port
#   The OpenVoxDB port
#
# @param soft_write_failure
#   Whether to enable soft write failure
#
# @param terminus_package
#   The OpenVoxDB terminus package
#
class puppet::server::openvoxdb (
  Stdlib::Host        $server             = undef,
  Stdlib::Port        $port               = 8081,
  Boolean             $soft_write_failure = false,
  Optional[String[1]] $terminus_package   = undef,
) {
  class { 'openvoxdb::master::config':
    puppetdb_server             => $server,
    puppetdb_port               => $port,
    puppetdb_soft_write_failure => $soft_write_failure,
    manage_storeconfigs         => false,
    restart_puppet              => false,
    terminus_package            => $terminus_package,
  }
  Class['openvoxdb::master::puppetdb_conf'] ~> Class['puppet::server::service']
}
