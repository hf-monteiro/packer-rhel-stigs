# RHEL 9 DISA STIG Image Hardening (Packer)

[![CI](https://github.com/hf-monteiro/packer-rhel-stigs/actions/workflows/ci.yml/badge.svg)](https://github.com/hf-monteiro/packer-rhel-stigs/actions/workflows/ci.yml)

Packer and Ansible pipeline for building a DISA STIG-hardened Red Hat Enterprise Linux 9 AMI on AWS. Applies CAT I, II and III controls with Red Hat's official `RedHatOfficial.rhel9_stig` role, which the ComplianceAsCode project generates from its RHEL 9 STIG profile.

## Architecture

```mermaid
flowchart LR
    SRC["Source\nRHEL 9 AMI\n(base_ami)"]

    subgraph Packer Build
        EC2["Temporary EC2\nInstance"]

        subgraph "Ansible provisioner (from the Packer host, over SSH)"
            GAL["galaxy_file\nRedHatOfficial.rhel9_stig 0.1.83\n+ collections"]
            USERS["users_list\nset user passwords"]
            STIG["rhel9_stig\nCAT I · II · III\n(stig_severity_tags)"]
            UNLOCK["users_unlock"]
        end
    end

    AMI["Hardened AMI\nSTIG-compliant RHEL 9"]

    SRC --> EC2
    EC2 --> GAL --> USERS --> STIG --> UNLOCK
    UNLOCK --> AMI
```

The build (`packer/builder.pkr.hcl`) has a single Ansible provisioner that runs on the Packer host and connects to the instance over SSH. RHEL 9 already ships Python 3.9, so nothing is installed on the instance before hardening. Packer installs the role and collections from `ansible/requirements.yml`, then runs `ansible/apply_stigs.yml` with `--tags` set from `stig_severity_tags` and `--skip-tags sudo_remove_nopasswd`, so Packer keeps sudo access as `ec2-user`.

`apply_stigs.yml` wraps the STIG role with two helper roles. `users_list` sets passwords for the users in `defaults/main.yml`, and `users_unlock` unlocks them after hardening. The defaults set `root` and `ec2-user` to the placeholder `@AnyPassword@`; change it before building an image anyone will use.

## Repository Structure

```
├── packer/
│   ├── packer.pkr.hcl         # Packer version and required plugins (amazon, ansible)
│   ├── sources.pkr.hcl        # Source AMI definition (amazon-ebs)
│   ├── builder.pkr.hcl        # Build block + Ansible provisioner
│   └── variables.pkr.hcl      # Packer input variables
└── ansible/
    ├── apply_stigs.yml        # Playbook: users_list → rhel9_stig → users_unlock
    ├── requirements.yml       # RedHatOfficial.rhel9_stig role + ansible.posix, community.general
    ├── inventory              # Localhost inventory for runs on the host itself
    ├── defaults/main.yml      # users_list and role variable overrides
    └── roles/
        ├── users_list/        # Sets passwords for users_list
        └── users_unlock/      # Unlocks users_list after hardening
```

## STIG Severity Tags

| Tag | Severity | Description |
|-----|----------|-------------|
| `high_severity` | CAT I | Critical findings — must fix |
| `medium_severity` | CAT II | Significant findings — should fix |
| `low_severity` | CAT III | Low-risk findings — good to fix |

All three run by default. To build with fewer, set `stig_severity_tags`, for example `packer build -var 'stig_severity_tags=["high_severity"]' .`.

## Packer Variables

All have placeholder defaults in `packer/variables.pkr.hcl`.

| Variable | Description |
|----------|-------------|
| `base_ami` | RHEL 9 source AMI ID |
| `ami_name` | Name for the hardened AMI (an existing AMI with this name is deregistered) |
| `subnet_id` | Subnet for the build instance (it gets a public IP) |
| `security_group_id` | Security group allowing SSH from the Packer host |
| `instance_type` | Build instance type (default `t3.medium`) |
| `stig_severity_tags` | Severity tiers to apply (default all three) |
| `region` | AWS region (default `us-east-1`) |

## Prerequisites

- A RHEL 9 source AMI (the role targets RHEL 9 only)
- [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) configured with IAM credentials that can run Packer's `amazon-ebs` builder
- [Packer](https://developer.hashicorp.com/packer/install) 1.10 or later
- [Ansible](https://docs.ansible.com/ansible/latest/installation_guide/intro_installation.html) (`ansible-core` 2.16 or later) on the machine running Packer

## Usage

```shell
cd packer
packer init .
packer validate .
packer build .
```

To run one severity tier on an existing RHEL 9 host instead:
```shell
cd ansible
ansible-galaxy role install -r requirements.yml
ansible-galaxy collection install -r requirements.yml
ansible-playbook -i inventory --tags "low_severity" --skip-tags "sudo_remove_nopasswd" apply_stigs.yml
```

## License

Released under the [MIT License](LICENSE). The `RedHatOfficial.rhel9_stig` role is not stored in this repository; it is installed from Ansible Galaxy and is BSD-3-Clause licensed by the [ComplianceAsCode](https://github.com/ComplianceAsCode/content) project.
