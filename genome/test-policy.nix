let
  assess = import ./invariants.nix;
  candidate = {
    scopes = [ "idle-cost" ];
    baseline = "previous";
    objective = "reduce idle CPU";
    recovery = "restore the previous generation and the state snapshot";
  };
  route = extra: (assess (candidate // extra)).route;
in
assert route {} == "isolated-experiment";
assert route { scopes = [ "visual-language" "idle-cost" ]; } == "human-review";
assert route { scopes = [ "model" ]; } == "human-review";
assert builtins.all (scope: route { scopes = [ scope ]; } == "human-review")
  [ "nixos-upgrade" "app-install" "app-update" "ux" "distribution" ];
assert route { scopes = [ "app-update" "authority" ]; } == "founder-ratification";
assert route { scopes = [ "mission" "observation" ]; } == "founder-ratification";
assert route { scopes = [ "observation" ]; } == "local-record-only";
assert route { scopes = [ "permissions" ]; } == "stop";
assert route { scopes = []; } == "stop";
assert route { scopes = [ "idle-cost" "other" ]; } == "stop";
assert route { recovery = ""; } == "stop";
assert route { baseline = null; } == "stop";
assert route { approved = true; } == "stop";
assert (assess {}).route == "stop";
assert !(assess candidate).activation;
assess candidate
