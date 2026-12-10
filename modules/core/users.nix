# User configuration
#
{ config, username, ... }:

{
  users = {
    mutableUsers = false;
    users.${username} = {
      isNormalUser = true;
      description = username;
      extraGroups = [ "wheel" ];
      hashedPasswordFile = config.age.secrets.user-password.path;
    };
    users.root.hashedPassword = "!"; # Disable root login
  };

  # Define the user password secret
  age.secrets.user-password.rekeyFile = ../../secrets/user-password.age;
}
