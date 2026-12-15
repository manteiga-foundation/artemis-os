# Classify a declaration, never execute it. Read untrusted proposals with fromJSON,
# not import. The reviewer must check the actual diff against the declared scopes.
proposal:
let
  charter = builtins.fromJSON (builtins.readFile ./constitution.json);
  text = x: builtins.isString x && builtins.match ".*[^[:space:]].*" x != null;
  fields = [ "baseline" "objective" "recovery" "scopes" ];
  valid = builtins.isAttrs proposal && builtins.attrNames proposal == fields
    && builtins.all text [ proposal.baseline proposal.objective proposal.recovery ]
    && builtins.isList proposal.scopes && proposal.scopes != []
    && builtins.all (s: text s && builtins.any (l: builtins.elem s l.keys) charter.levels) proposal.scopes;
  matches = builtins.filter (l: builtins.any (s: builtins.elem s l.keys) proposal.scopes) charter.levels;
  strictest = builtins.head matches;
in {
  route = if valid then strictest.route else "stop";
  level = if valid then strictest.level else null;
  activation = false;
}
