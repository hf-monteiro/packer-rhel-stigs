build {

  name = "linux-builder"
  source "source.amazon-ebs.vm" {
    ssh_username = "ec2-user"
  }

  # Runs from the Packer host over SSH. RHEL 9 ships Python 3.9, so nothing needs
  # to be installed on the instance first. galaxy_file installs the
  # RedHatOfficial.rhel9_stig role and its collections on the Packer host.
  provisioner "ansible" {
    playbook_file = "../ansible/apply_stigs.yml"
    galaxy_file   = "../ansible/requirements.yml"
    user          = "ec2-user"
    use_proxy     = false
    extra_arguments = [
      "--tags", join(",", var.stig_severity_tags),
      # Keep passwordless sudo for ec2-user so Packer can finish the build
      "--skip-tags", "sudo_remove_nopasswd",
    ]
  }

}
