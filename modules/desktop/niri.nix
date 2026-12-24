{
  delib,
  inputs,
  pkgs,
  ...
}:
delib.module {
  name = "desktop.niri";
  options = delib.singleEnableOption true;

  nixos.always = {
    imports = [ inputs.niri.nixosModules.niri ];
  };

  nixos.ifEnabled = { ... }: {
    programs.niri = {
      enable = true;
      package = pkgs.niri;
    };

    xdg.portal = {
      enable = true;
      extraPortals = with pkgs; [
        xdg-desktop-portal-gtk
        xdg-desktop-portal-gnome
      ];
      config.common.default = "*";
    };
  };

  home.ifEnabled =
    { myconfig, ... }:
    {
      imports = [
        (
          {
            pkgs,
            config,
            lib,
            ...
          }:
          with lib;
          let
            binds =
              {
                suffixes,
                prefixes,
                substitutions ? { },
              }:
              let
                replacer = replaceStrings (attrNames substitutions) (attrValues substitutions);
                format =
                  prefix: suffix:
                  let
                    actual-suffix =
                      if isList suffix.action then
                        {
                          action = head suffix.action;
                          args = tail suffix.action;
                        }
                      else
                        {
                          inherit (suffix) action;
                          args = [ ];
                        };
                    action = replacer "${prefix.action}-${actual-suffix.action}";
                  in
                  {
                    name = "${prefix.key}+${suffix.key}";
                    value.action.${action} = actual-suffix.args;
                  };
                pairs =
                  attrs: fn:
                  concatMap (
                    key:
                    fn {
                      inherit key;
                      action = attrs.${key};
                    }
                  ) (attrNames attrs);
              in
              listToAttrs (pairs prefixes (prefix: pairs suffixes (suffix: [ (format prefix suffix) ])));
          in
          {
            programs.niri = {
              settings = {
                environment = {
                  # Remaining vars (VK_DRIVER_FILES, QT_QPA_PLATFORM, EDITOR,
                  # NIXOS_OZONE_WL, …) come from core.environment
                  # sessionVariables.
                  DISPLAY = myconfig.constants.xwaylandDisplay;
                };
                # Input Configuration
                input = {
                  keyboard.xkb.layout = "us";
                  focus-follows-mouse.enable = true;
                  mouse.accel-speed = 1.0;
                  touchpad = {
                    tap = true;
                    dwt = true;
                    natural-scroll = true;
                    click-method = "clickfinger";
                  };
                  tablet.map-to-output = "eDP-1";
                  touch.map-to-output = "eDP-1";
                };

                # Workspace Configuration
                prefer-no-csd = true;
                workspaces = {
                  terminal = { };
                  browser = { };
                };

                # Layout Configuration
                layout = {
                  gaps = 4;
                  struts = {
                    top = 0;
                    bottom = 0;
                    left = 0;
                    right = -4;
                  };
                  focus-ring.enable = false;
                  border = {
                    enable = true;
                    width = 2;
                  };
                  background-color = "transparent";
                };

                overview = {
                  workspace-shadow.enable = false;
                };

                hotkey-overlay.skip-at-startup = true;

                # Keybindings Configuration
                binds =
                  with config.lib.niri.actions;
                  let
                    sh = spawn "sh" "-c";
                  in
                  lib.attrsets.mergeAttrsList [
                    # Basic Application Controls
                    {
                      "Mod+T".action = sh "niri msg action focus-workspace terminal && ghostty";
                      "Mod+D".action = spawn "lookapp" "--toggle";
                      "Mod+E".action = spawn "nautilus";
                      "Mod+L".action =
                        sh ''notify-send "Locking Screen" "Your screen is being locked." --icon=system-lock-screen && noctalia msg session lock '';
                      "Mod+Shift+L".action =
                        sh ''notify-send "Suspending Device" "System will suspend now." --icon=system-suspend && systemctl suspend-then-hibernate'';
                      "Mod+Q".action = close-window;
                      "Mod+V".action = sh "noctalia msg panel-toggle clipboard";
                      "Mod+Semicolon".action = spawn "emote";
                    }

                    # Screenshot Controls
                    {
                      "Print".action = sh "flameshot full --clipboard";
                      "Shift+Print".action = sh "flameshot gui";
                    }

                    # Screen Recording Controls (toggle: press again to stop)
                    {
                      "Mod+Shift+R".action =
                        sh "if pkill -INT wf-recorder; then notify-send 'Recording stopped' --icon=media-record; else mkdir -p ~/Videos && notify-send 'Recording started (Mod+Shift+R to stop)' --icon=media-record && wf-recorder -g \"$(slurp)\" -f ~/Videos/rec-$(date +%Y%m%d-%H%M%S).mp4; fi";
                    }

                    # Media Controls
                    {
                      "XF86AudioRaiseVolume".action = sh "noctalia msg volume-up";
                      "XF86AudioLowerVolume".action = sh "noctalia msg volume-down";
                      "XF86AudioMute".action = sh "noctalia msg volume-mute";

                      "XF86MonBrightnessUp".action = sh "noctalia msg brightness-up";
                      "XF86MonBrightnessDown".action = sh "noctalia msg brightness-down";
                      "XF86AudioPlay".action = sh "noctalia msg media toggle";
                      "XF86AudioNext".action = sh "noctalia msg media next";
                      "XF86AudioPrev".action = sh "noctalia msg media previous";
                    }

                    # Window Navigation
                    {
                      "Mod+Tab".action = focus-window-down-or-column-right;
                      "Mod+Shift+Tab".action = focus-window-up-or-column-left;
                      "Mod+O".action = toggle-overview;
                      "Mod+Shift+Slash".action = show-hotkey-overlay;
                    }

                    # Directional Controls
                    (binds {
                      suffixes = {
                        "Left" = "column-left";
                        "Down" = "window-down";
                        "Up" = "window-up";
                        "Right" = "column-right";
                      };
                      prefixes = {
                        "Mod" = "focus";
                        "Mod+Ctrl" = "move";
                        "Mod+Shift" = "focus-monitor";
                        "Mod+Shift+Ctrl" = "move-window-to-monitor";
                      };
                      substitutions = {
                        "monitor-column" = "monitor";
                        "monitor-window" = "monitor";
                      };
                    })

                    # Column Navigation
                    (binds {
                      suffixes = {
                        "Home" = "first";
                        "End" = "last";
                      };
                      prefixes = {
                        "Mod" = "focus-column";
                        "Mod+Ctrl" = "move-column-to";
                      };
                    })

                    # Workspace Navigation
                    (binds {
                      suffixes = {
                        "U" = "workspace-down";
                        "I" = "workspace-up";
                      };
                      prefixes = {
                        "Mod" = "focus";
                        "Mod+Ctrl" = "move-window-to";
                        "Mod+Shift" = "move";
                      };
                    })

                    # Workspace Number Bindings
                    (binds {
                      suffixes = builtins.listToAttrs (
                        map (n: {
                          name = toString n;
                          value = [
                            "workspace"
                            n
                          ];
                        }) (range 1 9)
                      );
                      prefixes = {
                        "Mod" = "focus";
                        "Mod+Ctrl" = "move-window-to";
                      };
                    })

                    # Window Management
                    {
                      "Mod+Shift+T".action = focus-workspace "terminal";
                      "Mod+Shift+Z".action = focus-workspace "browser";
                      # Manual refresh for the nixos-updates bar widget
                      # (left-click on the widget does the same).
                      "Mod+Shift+U".action = sh "noctalia msg plugin ntsv/nixos-updates:updates all check";
                      "Mod+Shift+K".action =
                        sh "if systemctl is-active --quiet kanata-default; then systemctl stop kanata-default && notify-send 'Kanata off' --icon=input-keyboard; else systemctl start kanata-default && notify-send 'Kanata on (homerow mods)' --icon=input-keyboard; fi";
                      "Mod+Comma".action = consume-window-into-column;
                      "Mod+Period".action = expel-window-from-column;
                      "Mod+R".action = switch-preset-column-width;
                      "Mod+F".action = maximize-column;
                      "Mod+Shift+F".action = fullscreen-window;
                      "Mod+Ctrl+F".action = toggle-window-floating;
                      "Mod+C".action = center-column;
                      "Mod+Minus".action = set-column-width "-10%";
                      "Mod+Plus".action = set-column-width "+10%";
                      "Mod+Shift+Minus".action = set-window-height "-10%";
                      "Mod+Shift+Plus".action = set-window-height "+10%";
                      "Mod+Shift+E".action = quit;
                      "Mod+Shift+P".action = power-off-monitors;
                    }
                  ];

                # Startup Applications
                spawn-at-startup = [
                  {
                    command = [
                      "${
                        lib.makeBinPath [
                          inputs.niri.packages.${pkgs.stdenv.hostPlatform.system}.xwayland-satellite-unstable
                        ]
                      }/xwayland-satellite"
                      myconfig.constants.xwaylandDisplay
                    ];
                  }
                  { command = [ "systemctl --user reset-failed niri-flake-polkit.service" ]; }
                  { command = [ "dex" ]; }
                  { command = [ "noctalia" ]; }
                  { command = [ "lookapp" ]; }
                ];

                layer-rules = [
                  {
                    matches = [ { namespace = "^noctalia-backdrop$"; } ];
                    place-within-backdrop = true;
                  }
                  {
                    matches = [ { namespace = "^noctalia-wallpaper$"; } ];
                    place-within-backdrop = true;
                  }
                  {
                    # wayprompt is a layer-shell client, so niri only
                    # shadows it when a layer rule explicitly asks for
                    # it. Radius matches the dialog's corner-radius=0
                    # in modules/programs/wayprompt/config.ini.mustache.
                    matches = [ { namespace = "^wayprompt$"; } ];
                    shadow = {
                      enable = true;
                      softness = 24;
                      spread = 4;
                      offset = {
                        x = 0;
                        y = 6;
                      };
                      color = "#00000080";
                    };
                    geometry-corner-radius = {
                      top-left = 0.0;
                      top-right = 0.0;
                      bottom-right = 0.0;
                      bottom-left = 0.0;
                    };
                  }
                ];

                # Window Rules
                window-rules = [
                  {
                    draw-border-with-background = false;
                    geometry-corner-radius =
                      let
                        r = 8.0;
                      in
                      {
                        top-left = r;
                        top-right = r;
                        bottom-left = r;
                        bottom-right = r;
                      };
                    clip-to-geometry = true;
                  }
                  {
                    matches = [ { app-id = "^lookapp$"; } ];
                    open-floating = true;
                  }
                  {
                    matches = [ { app-id = "ghostty"; } ];
                    opacity = 0.9;
                    open-maximized = true;
                    open-on-workspace = "terminal";
                  }
                  {
                    matches = [ { app-id = "zen"; } ];
                    open-maximized = true;
                    open-on-workspace = "browser";
                  }
                ];
              };
            };

            programs.ghostty = {
              enable = true;
              enableBashIntegration = true;
              installVimSyntax = true;
            };
            services.hypridle = {
              enable = true;
              settings = {
                general = {
                  ignore_dbus_inhibit = false;
                  lock_cmd = "noctalia msg session lock";
                  before_sleep_cmd = "noctalia msg session lock";
                };
                listener = [
                  {
                    timeout = 300;
                    on-timeout = "noctalia msg session lock";
                  }
                  {
                    timeout = 600;
                    on-timeout = "systemctl suspend-then-hibernate";
                  }
                ];
              };
            };

            home.packages = with pkgs; [
              dex
              brightnessctl
              # slurp feeds the wf-recorder region picker below.
              slurp
              wf-recorder
              emote
              nautilus
              inputs.niri.packages.${pkgs.stdenv.hostPlatform.system}.xwayland-satellite-unstable
            ];
          }
        )
      ];
    };
}
