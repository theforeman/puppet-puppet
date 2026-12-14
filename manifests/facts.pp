# Class: puppet::facts
# Configures custom Puppet facts.
#
# @summary Configures custom Puppet facts.
#
# @param custom_facts Optional hash of custom facts to write to the local facts file.
# https://docs.openvoxproject.org/openfact/latest/external_facts.html 

class puppet::facts (
  Optional[Hash] $custom_facts = undef
) {
  if $custom_facts {
    validate_hash($custom_facts)

    file { '/opt/puppetlabs/facter/facts.d/local.yaml':
      ensure  => file,
      owner   => 'root',
      group   => 'puppet',
      mode    => '0640',
      content => template('puppet/local_facts.yaml.erb'),
    }
  }
}
