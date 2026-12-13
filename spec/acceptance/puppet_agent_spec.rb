require 'spec_helper_acceptance'

describe 'Scenario: puppet agent with non-default settings' do
  before(:context) do
    on default, 'puppet resource service puppet ensure=stopped enable=false'
  end

  context 'with runmode service' do
    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-MANIFEST
        class { 'puppet':
          agent_server_hostname     => 'puppet.example.com',
          agent_server_port         => 8141,
          client_certname           => 'agent.example.com',
          environment               => 'acceptance',
          runinterval               => 3600,
          splay                     => true,
          prerun_command            => '/bin/true pre',
          postrun_command           => '/bin/true post',
          additional_settings       => { 'strict_variables' => true },
          agent_additional_settings => { 'graph' => true, 'summarize' => true },
          runmode                   => 'service',
        }
        MANIFEST
      end
    end

    describe file('/etc/puppetlabs/puppet/puppet.conf') do
      it { is_expected.to be_file }
      it { is_expected.to be_owned_by 'root' }
      its(:content) { is_expected.to match(/^\[main\]$/) }
      its(:content) { is_expected.to match(/^\s+server = puppet\.example\.com$/) }
      its(:content) { is_expected.to match(/^\s+certname = agent\.example\.com$/) }
      its(:content) { is_expected.to match(/^\s+strict_variables = true$/) }
      its(:content) { is_expected.to match(/^\[agent\]$/) }
      its(:content) { is_expected.to match(/^\s+masterport = 8141$/) }
      its(:content) { is_expected.to match(/^\s+environment = acceptance$/) }
      its(:content) { is_expected.to match(/^\s+runinterval = 3600$/) }
      its(:content) { is_expected.to match(/^\s+splay = true$/) }
      its(:content) { is_expected.to match(%r{^\s+prerun_command = /bin/true pre$}) }
      its(:content) { is_expected.to match(%r{^\s+postrun_command = /bin/true post$}) }
      its(:content) { is_expected.to match(/^\s+summarize = true$/) }
      its(:content) { is_expected.to match(/^\s+graph = true$/) }
    end

    # Puppet itself must resolve the agent section to the managed values
    describe command('puppet config print server serverport environment runinterval postrun_command --section agent') do
      its(:exit_status) { is_expected.to eq 0 }
      its(:stdout) { is_expected.to match(/^server = puppet\.example\.com$/) }
      its(:stdout) { is_expected.to match(/^serverport = 8141$/) }
      its(:stdout) { is_expected.to match(/^environment = acceptance$/) }
      its(:stdout) { is_expected.to match(/^runinterval = 3600$/) }
      its(:stdout) { is_expected.to match(%r{^postrun_command = /bin/true post$}) }
    end

    describe service('puppet') do
      it { is_expected.to be_running }
      it { is_expected.to be_enabled }
    end

    describe file('/etc/systemd/system/puppet-run.timer') do
      it { is_expected.not_to exist }
    end
  end

  context 'with runmode systemd.timer' do
    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-MANIFEST
        class { 'puppet':
          agent_server_hostname      => 'puppet.example.com',
          runmode                    => 'systemd.timer',
          run_hour                   => 4,
          run_minute                 => 15,
          systemd_randomizeddelaysec => 300,
        }
        MANIFEST
      end
    end

    describe service('puppet') do
      it { is_expected.not_to be_running }
      it { is_expected.not_to be_enabled }
    end

    describe service('puppet-run.timer') do
      it { is_expected.to be_running }
      it { is_expected.to be_enabled }
    end

    describe file('/etc/systemd/system/puppet-run.timer') do
      it { is_expected.to be_file }
      its(:content) { is_expected.to match(/^OnCalendar=\*-\*-\* 4:15:00$/) }
      its(:content) { is_expected.to match(/^RandomizedDelaySec=300$/) }
    end

    describe file('/etc/systemd/system/puppet-run.service') do
      it { is_expected.to be_file }
      its(:content) { is_expected.to match(%r{^ExecStart=/\S+/bin/puppet agent .* --onetime }) }
    end
  end

  context 'with runmode none' do
    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-MANIFEST
        class { 'puppet':
          agent_server_hostname => 'puppet.example.com',
          runmode               => 'none',
        }
        MANIFEST
      end
    end

    describe service('puppet') do
      it { is_expected.not_to be_running }
      it { is_expected.not_to be_enabled }
    end

    describe file('/etc/systemd/system/puppet-run.timer') do
      it { is_expected.not_to exist }
    end

    describe file('/etc/systemd/system/puppet-run.service') do
      it { is_expected.not_to exist }
    end
  end
end
