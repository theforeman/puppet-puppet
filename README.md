[![Puppet Forge](https://img.shields.io/puppetforge/v/theforeman/puppet.svg)](https://forge.puppetlabs.com/theforeman/puppet)
[![CI](https://github.com/theforeman/puppet-puppet/actions/workflows/ci.yml/badge.svg?event=schedule)](https://github.com/theforeman/puppet-puppet/actions/workflows/ci.yml)

# Puppet module for installing the Puppet agent and server

Installs and configures the Puppet agent and optionally a Puppet server (when
`server` is true).  Part of the [Foreman installer](https://github.com/theforeman/foreman-installer)
or to be used as a Puppet module.

Many puppet.conf options for agents, servers and other are parameterized, with
class documentation provided at the top of the manifests. In addition, there
are hash parameters for each configuration section that can be used to supply
any options that are not explicitly supported.

## Compatibility

See the module metadata for supported operating systems and compatible Puppet
versions. The Puppetserver version should also match this.

## Environments support

The module helps configure Puppet environments using directory environments.
These are set up under /etc/puppetlabs/code/environments.

## Git repo support

Environments can be backed by git by setting `server_git_repo` to true, which
sets up `/var/lib/puppet/puppet.git` where each branch maps to one environment.
Avoid using 'server' as this name isn't permitted.  On each push to the repo, a
hook updates `/etc/puppet/environments` with the contents of the branch.

Permissions can be controlled via the `git_repo_{user,group,hook_mode,umask}`
parameters.

Requires [puppetlabs/vcsrepo](https://forge.puppetlabs.com/puppetlabs/vcsrepo) >= 5.2.0.

## Foreman integration

The Foreman integration is optional, but on by default when `server` is true.
It can be disabled by setting `server_foreman` to false.

Requires [theforeman/puppetserver_foreman](https://forge.puppetlabs.com/theforeman/puppetserver_foreman).

Since version 15.0.0 the integration bits depend on the standalone module where
previously it depended on
[theforeman/foreman](https://forge.puppetlabs.com/theforeman/foreman)

There is also optional integration for [katello/certs](https://forge.puppetlabs.com/katello/certs).
This can be enabled via Hiera:

```yaml
puppet::server::foreman::katello: true
```

Then the `foreman_ssl_{ca,cert,key}` parameters are ignored and `certs::puppet` is used as a source.

## PuppetDB / OpenVoxDB integration

The Puppet server can be configured to export catalogs and reports to a PuppetDB or OpenVoxDB instance.
OpenVoxDB is a drop-in replacement for PuppetDB.
Choose one of the following, each backed by its own module and wrapper class of this module:

| Implementation | Module                                                                  | This module's class         |
|----------------|-------------------------------------------------------------------------|-----------------------------|
| PuppetDB       | [puppetlabs/puppetdb](https://forge.puppetlabs.com/puppetlabs/puppetdb) | `puppet::server::puppetdb`  |
| OpenVoxDB      | [puppet/openvoxdb](https://forge.puppet.com/modules/puppet/openvoxdb)   | `puppet::server::openvoxdb` |

Both modules use the same class parameters, and so do both wrapper classes.
Use the server class of the chosen module (`puppetdb::server` or `openvoxdb::server`) to install the database server and this module to configure the Puppet server to connect to it.
Only declare one of the two wrapper classes.

For either implementation, set `server_reports` and `server_storeconfigs` on the `puppet` class:

```puppet
class { 'puppet':
  server              => true,
  server_reports      => 'puppetdb,foreman',
  server_storeconfigs => true,
}
```

The examples below show only the integration, which is the same apart from the class names.
They don't install the database server.

### PuppetDB

Requires [puppetlabs/puppetdb](https://forge.puppetlabs.com/puppetlabs/puppetdb)

```puppet
class { 'puppet::server::puppetdb':
  server => 'mypuppetdb.example.com',
}
```

To also install PuppetDB, you need the `puppetdb` class

```puppet
include puppetdb
class { 'puppet::server::puppetdb':
  server => 'mypuppetdb.example.com',
}
```

Then the PuppetDB module will also configure postgresql and setup the database.
To manage postgresql on your own, see [Managing PostgreSQL yourself](#managing-postgresql-yourself).

Make sure your PuppetDB ciphers are compatible with your Puppet server ciphers, ie that the two following parameters match:

```
puppet::server::cipher_suites
puppetdb::server::cipher_suites
```

To use the OpenVoxProject packages with the PuppetDB module see [OpenVoxProject packages](#openvoxproject-packages) below.

### OpenVoxDB

Requires [puppet/openvoxdb](https://forge.puppet.com/modules/puppet/openvoxdb)

```puppet
class { 'puppet::server::openvoxdb':
  server => 'mypuppetdb.example.com',
}
```

To also install OpenVoxDB, you need the `openvoxdb` class

```puppet
include openvoxdb
class { 'puppet::server::openvoxdb':
  server => 'mypuppetdb.example.com',
}
```

Then the OpenVoxDB module will also configure postgresql and setup the database.
To manage postgresql on your own, see [Managing PostgreSQL yourself](#managing-postgresql-yourself).

Make sure your OpenVoxDB ciphers are compatible with your Puppet server ciphers, ie that the two following parameters match:

```
puppet::server::cipher_suites
openvoxdb::server::cipher_suites
```

The `openvoxdb` module installs the OpenVoxProject packages by default.

### Managing PostgreSQL yourself

Both modules configure postgresql and set up the database by default.
To manage the postgresql installation on your own, declare it first:

```puppet
class { 'postgresql::globals':
  encoding            => 'UTF-8',
  locale              => 'en_US.UTF-8',
  version             => '15',
  manage_package_repo => true,
}
class { 'postgresql::server':
  listen_addresses => '127.0.0.1',
}
postgresql::server::extension { 'pg_trgm':
  database => 'puppetdb',
  require  => Postgresql::Server::Db['puppetdb'],
  before   => Service['puppetdb'],
}
```

Then declare the database class of your choice with `manage_dbserver => false`:

```puppet
class { 'puppetdb':
  manage_dbserver => false,
}
class { 'puppet::server::puppetdb':
  server => 'mypuppetdb.example.com',
}
```

```puppet
class { 'openvoxdb':
  manage_dbserver => false,
}
class { 'puppet::server::openvoxdb':
  server => 'mypuppetdb.example.com',
}
```

Above code will install Puppetserver/PuppetDB (or OpenVoxDB)/PostgreSQL on a single server.
It will use the upstream postgresql repositories.
It was tested on Ubuntu.

### OpenVoxProject packages

By default, the Perforce packages are used.
[Since November 2024, they don't receive updates anymore](https://www.puppet.com/blog/open-source-puppet-updates-2025).
To use the new [OpenVoxProject packages](https://voxpupuli.org/openvox/), update the package names:

```yaml
---
puppet::client_package: openvox-agent
puppet::server_package: openvox-server

puppetdb::puppetdb_package: openvoxdb
puppetdb::master::config::terminus_package: openvoxdb-termini
```

If you replace the Perforce agent or server packages and switch to the OpenVox implementation by hand, without setting anything in Hiera, the module will detect this and just keeps working, no changes required.

Further installation instructions are also documented on the [OpenVox project page](https://voxpupuli.org/openvox/install/).

# Installation

Available from GitHub (via cloning or tarball), [Puppet Forge](https://forge.puppetlabs.com/theforeman/puppet)
or as part of the Foreman installer.

# Usage

As a parameterized class, all the configurable options can be overridden from your
wrapper classes or even your ENC (if it supports param classes). For example:

```puppet
# Agent and cron (or daemon):
class { 'puppet': runmode => 'cron', agent_server_hostname => 'hostname' }

# Agent with an ordered list of Puppet servers:
class { 'puppet':
  agent_server_list => ['local.example.com:8140', 'central.example.com'],
}

# Agent and puppetserver:
class { 'puppet': server => true }

# You want to use git?
class { 'puppet':
  server          => true
  server_git_repo => true
}

# Maybe you're using gitolite, new hooks, and a different port?
class { 'puppet':
  server                   => true
  server_port              => 8141,
  server_git_repo          => true,
  server_git_repo_path     => '/var/lib/gitolite/repositories/puppet.git',
  server_post_hook_name    => 'post-receive.puppet',
  server_post_hook_content => 'puppetserver/post-hook.puppet',
}

# Configure server without Foreman integration
class { 'puppet':
  server                => true,
  server_foreman        => false,
  server_reports        => 'store',
  server_external_nodes => '',
}

# Want to integrate with an existing PuppetDB?
class { 'puppet':
  server              => true,
  server_reports      => 'puppetdb,foreman',
  server_storeconfigs => true,
}
class { 'puppet::server::puppetdb':
  server => 'mypuppetdb.example.com',
}
```

Look in _init.pp_ for what can be configured this way, see Contributing if anything
doesn't work.

To use this in standalone mode, edit a file (e.g. install.pp), put in a class resource,
as per the examples above, and the execute _puppet apply_ e.g:

```sh
puppet apply --modulepath /path_to/extracted_tarball <<EOF
class { 'puppet': server => true }
EOF
```

# Advanced scenarios

An HTTP (non-SSL) puppetserver instance can be set up (standalone or in addition to
the SSL instance) by setting the `server_http` parameter to `true`. This is useful for
reverse proxy or load balancer scenarios where the proxy/load balancer takes care of SSL
termination. The HTTP puppetserver instance expects the `X-Client-Verify`, `X-SSL-Client-DN`
and `X-SSL-Subject` HTTP headers to have been set on the front end server.

The listening port can be configured by setting `server_http_port` (which defaults to 8139).

For puppetserver, this HTTP instance accepts **ALL** connections and no further restrictions can be configured.

**Note that running an HTTP puppetserver is a huge security risk when improperly
configured. Allowed hosts should be tightly controlled; anyone with access to an allowed
host can access all client catalogues and client certificates.**

```puppet
# Configure an HTTP puppetserver vhost in addition to the standard SSL vhost
class { '::puppet':
  server               => true,
  server_http          => true,
  server_http_port     => 8130, # default: 8139
}
```

# Manage Facter/Openfact configuration

This module can manage the Facter/Openfact configuration if requested.

```puppet
class { 'puppet':
  # ...
  facter_config => {
    blocklist => [
      'EC2',         # Remove if running in AWS cloud
      'az_metadata', # Remove if running in Azure cloud
      'cloud',       # Remove if running in any cloud
      'load_averages',
      'memory_noise',
      'mountpoints',
      'processors.speed',
      'system_uptime',
    ],
    ttls => [
      { 'timezone' => '7 days' },
      { 'networking.fqdn' => '1 hour' },
    ],
    'fact-groups' => {
      'memory_noise' => [
        'memory.swap.available',
        'memory.swap.available_bytes',
        'memory.swap.capacity',
        'memory.swap.used',
        'memory.swap.used_bytes',
        'memory.system.available',
        'memory.system.available_bytes',
        'memory.system.capacity',
        'memory.system.used',
        'memory.system.used_bytes',
      ],
    }
  }
}
```

This is also possible with Hiera:

```yaml
puppet::facter_config:
  blocklist:
    - 'EC2'          # Remove if running in AWS cloud
    - 'az_metadata'  # Remove if running in Azure cloud
    - 'cloud'        # Remove if running in any cloud
    - 'load_averages'
    - 'memory_noise'
    - 'mountpoints'
    - 'processors.speed'
    - 'system_uptime'
  ttls:
    - timezone: 30 days
    - 'networking.fqdn': 1 hour
  fact-groups:
    memory_noise:
      - 'memory.swap.available'
      - 'memory.swap.available_bytes'
      - 'memory.swap.capacity'
      - 'memory.swap.used'
      - 'memory.swap.used_bytes'
      - 'memory.system.available'
      - 'memory.system.available_bytes'
      - 'memory.system.capacity'
      - 'memory.system.used'
      - 'memory.system.used_bytes'
```

# Contributing

* Fork the project
* Commit and push until you are happy with your contribution

# More info

See https://theforeman.org or at #theforeman irc channel on freenode

Copyright (c) 2010-2012 Ohad Levy

This program and entire repository is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.
You should have received a copy of the GNU General Public License
along with this program.  If not, see <https://www.gnu.org/licenses/>.
