{
  lib,
  pkgs,
  pkgsUnstable,
  ...
}:
let
  # NixOS filters its system bundle, but certifi also references standalone cacert.
  blacklist = [
    "Comodo AAA Services root"
    "emSign ECC Root CA - G3"
    "emSign Root CA - C1"
    "emSign ECC Root CA - C3"
  ];
  packageSets = [ pkgs ] ++ lib.optional (pkgs.path != pkgsUnstable.path) pkgsUnstable;
  pipVersion = "26.2.2";
  pipWheel = pkgs.fetchurl {
    url = "https://files.pythonhosted.org/packages/3f/06/3e4420302363fbb71be3c7f35ce042f54bfca330e3e66b3a2e3c4cca579f/pip-26.2.2-py3-none-any.whl";
    sha256 = "fd7f4dfa8190e014013b9f08f3e973f4e4c26ffd179a204895533a7254813a70";
  };

  replacementsFor =
    packages:
    let
      # These roots were removed from newer NSS releases. Keep distrusting them
      # when present, while allowing precisely these three to already be absent.
      buildcatrust = packages.buildcatrust.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          substituteInPlace buildcatrust/cli.py --replace-fail \
            'unseen_blocklist = blocklist - saw_blocklist' \
            'unseen_blocklist = blocklist - saw_blocklist - {"emSign ECC Root CA - G3", "emSign Root CA - C1", "emSign ECC Root CA - C3"}'
        '';
      });
      cacert = packages.cacert.override { inherit blacklist buildcatrust; };
      pythonReplacements =
        python:
        let
          certifi = python.pkgs.certifi;
          pip = python.pkgs.pip;
        in
        [
          {
            oldDependency = python;
            newDependency =
              packages.runCommandLocal python.name
                {
                  nativeBuildInputs = [ packages.nix.out ];
                  disallowedReferences = [ python ];
                }
                ''
                  set -o pipefail
                  # Rewrite self-references in the packaged interpreter before changing its wheel.
                  oldName=$(basename ${python})
                  newName=$(basename "$out")
                  test "''${oldName:33}" = "''${newName:33}"
                  nix-store --dump ${python} \
                    | sed "s/''${oldName:0:32}/''${newName:0:32}/g" \
                    | nix-store --restore "$out"

                  ensurepipDir="$out/lib/${python.libPrefix}/ensurepip"
                  bundledWheel=("$ensurepipDir"/_bundled/pip-*.whl)
                  test "''${#bundledWheel[@]}" -eq 1
                  test -f "''${bundledWheel[0]}"
                  bundledVersion=$(basename "''${bundledWheel[0]}")
                  bundledVersion="''${bundledVersion#pip-}"
                  bundledVersion="''${bundledVersion%%-*}"
                  if [ "$bundledVersion" != "${pipVersion}" ] &&
                     [ "$(printf '%s\n' "$bundledVersion" "${pipVersion}" | sort -V | head -n1)" = "$bundledVersion" ]; then
                    chmod u+w "$ensurepipDir" "$ensurepipDir/_bundled"
                    rm "''${bundledWheel[0]}"
                    cp ${pipWheel} "$ensurepipDir/_bundled/pip-${pipVersion}-py3-none-any.whl"
                    substituteInPlace "$ensurepipDir/__init__.py" \
                      --replace-fail "_PIP_VERSION = \"$bundledVersion\"" '_PIP_VERSION = "${pipVersion}"'
                    rm -rf "$ensurepipDir/__pycache__"
                  fi
                '';
          }
          {
            oldDependency = certifi;
            newDependency = certifi.override { inherit cacert; };
          }
          {
            oldDependency = pip;
            newDependency = pip.overridePythonAttrs (old: {
              postPatch = (old.postPatch or "") + ''
                cp ${cacert}/etc/ssl/certs/ca-bundle.crt src/pip/_vendor/certifi/cacert.pem
              '';
            });
          }
        ];
    in
    [
      {
        oldDependency = packages.cacert;
        newDependency = cacert;
      }
    ]
    ++
      lib.optional (packages ? electron_42 && lib.versionOlder packages.electron_42.version "42.11.16")
        {
          oldDependency = packages.electron_42.unwrapped;
          newDependency = packages.electron_42-bin.overrideAttrs (_: {
            # Reference rewriting requires the replacement name to keep its length.
            pname = packages.electron_42.unwrapped.pname;
            version = "42.11.16";
            src = packages.fetchurl {
              url = "https://github.com/electron/electron/releases/download/v42.11.16/electron-v42.11.16-linux-x64.zip";
              sha256 = "e27e9ec78d12edc83c817a1454b706530c000eedd217f65aed2a5d9657ec1be0";
            };
          });
        }
    ++ lib.concatMap pythonReplacements (
      lib.unique [
        packages.python3
        packages.python311
        packages.python313
      ]
    );
in
{
  # These fleet-wide rules intentionally include packages absent on some hosts.
  # Keep upstream's closure filtering without its per-rule warning noise. The
  # wrapper preserves .override for NixOS's configured Nix implementation.
  nixpkgs.overlays = [
    (_final: previous: {
      replaceDependencies = lib.makeOverridable (
        overrides: args: (previous.replaceDependencies.override overrides) ({ verbose = false; } // args)
      ) { };
    })
  ];

  # Temporary security hotfixes while upstream packages lag. Rewriting references
  # avoids recompiling the desktop's build toolchains for a CA-list change.
  system.replaceDependencies.replacements = lib.concatMap replacementsFor packageSets;
}
