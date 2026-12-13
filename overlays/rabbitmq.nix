_final: prev:
let
  version = "4.3.8";
  upstream = prev.rabbitmq-server;
in
{
  rabbitmq-server =
    if prev.lib.versionOlder upstream.version version then
      upstream.overrideAttrs (oldAttrs: {
        inherit version;
        src = prev.fetchurl {
          url = "https://github.com/rabbitmq/rabbitmq-server/releases/download/v${version}/rabbitmq-server-${version}.tar.xz";
          hash = "sha256-QCNUpu6mqUS3yztBM+LMsphuDHVnhBWK+3HW5BGP/Gc=";
        };

        nativeBuildInputs = oldAttrs.nativeBuildInputs ++ [ prev.buildPackages.beam27Packages.erlang ];
        postPatch = (oldAttrs.postPatch or "") + ''
          patchShebangs --build deps/rabbitmq_management/scripts/precompile_ejs_templates
        '';
      })
    else
      upstream;
}
