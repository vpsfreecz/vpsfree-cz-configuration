{ lib, ... }:
{
  # Preserve the site's strict filtering when NixOS defaults to loose filtering.
  networking.firewall.checkReversePath = lib.mkDefault "strict";
}
