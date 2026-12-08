def "parse vars" [] {
  $in | from csv --noheaders --no-infer | rename 'op' 'name' 'value'
}

def --env "update-env" [] {
  for $var in $in {
    if $var.op == "set" {
      if ($var.name =~ '(?i)^path$') {
        $env.PATH = ($var.value | split row (char esep))
      } else {
        load-env {($var.name): $var.value}
      }
    } else if $var.op == "hide" {
      try { hide-env $var.name }
    }
  }
}
export-env {
  $env.PATH = (r#'/Users/jenkin/.local/share/mise/shims:/opt/homebrew/bin:/opt/homebrew/sbin:/Users/jenkin/.cargo/bin:/Users/jenkin/.bun/bin:/opt/homebrew/opt/mise/bin:/Users/jenkin/.local/share/mise/installs/node/24.21.0/bin:/Users/jenkin/.local/bin:/Applications/Obsidian.app/Contents/MacOS:/opt/homebrew/opt/postgresql@17/bin:/opt/homebrew/opt/openjdk@17/bin:/Users/jenkin/.antigravity/antigravity/bin:/opt/local/bin:/Users/jenkin/.cargo/bin:/Users/jenkin/.bun/bin:/usr/local/bin:/System/Cryptexes/App/usr/bin:/usr/bin:/bin:/usr/sbin:/sbin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/local/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/appleinternal/bin:/pkg/env/global/bin:/Library/Apple/usr/bin:/Users/jenkin/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS:/Users/jenkin/Library/Application Support/com.superlogical.rex/RexServer/Versions/2061/Rex Server.app/Contents/MacOS'# | split row (char esep))

  'hide,LUA_INIT,
set,PATH,/opt/homebrew/bin:/opt/homebrew/sbin:/Users/jenkin/.cargo/bin:/Users/jenkin/.bun/bin:/opt/homebrew/opt/mise/bin:/Users/jenkin/.local/share/mise/installs/node/24.21.0/bin:/Users/jenkin/.local/bin:/Applications/Obsidian.app/Contents/MacOS:/opt/homebrew/opt/postgresql@17/bin:/opt/homebrew/opt/openjdk@17/bin:/Users/jenkin/.antigravity/antigravity/bin:/opt/local/bin:/Users/jenkin/.cargo/bin:/Users/jenkin/.bun/bin:/usr/local/bin:/System/Cryptexes/App/usr/bin:/usr/bin:/bin:/usr/sbin:/sbin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/local/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/appleinternal/bin:/pkg/env/global/bin:/Library/Apple/usr/bin:/Users/jenkin/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS:/Users/jenkin/Library/Application Support/com.superlogical.rex/RexServer/Versions/2061/Rex Server.app/Contents/MacOS
hide,MISE_SHELL,
hide,__MISE_DIFF,
hide,__MISE_SESSION,' | parse vars | update-env
  $env.MISE_SHELL = "nu"
  let mise_hook = {
    condition: { "MISE_SHELL" in $env }
    code: { mise_hook }
  }
  add-hook hooks.pre_prompt $mise_hook
  add-hook hooks.env_change.PWD $mise_hook
}

def --env add-hook [field: cell-path new_hook: any] {
  let field = $field | split cell-path | update optional true | into cell-path
  let old_config = $env.config? | default {}
  let old_hooks = $old_config | get $field | default []
  $env.config = ($old_config | upsert $field ($old_hooks ++ [$new_hook]))
}

# `main` is a Nushell command, so the external completer that `mise completion nu`
# installs never sees `mise <Tab>`. Ask mise for the candidates instead.
def "nu-complete mise" [context: string] {
  let out = (try { ^"/opt/homebrew/bin/mise" __complete_word__ --shell nu --line $context | complete } catch { null })
  if $out == null or $out.exit_code != 0 { return null }
  let marker = "\u{1}"
  let lines = ($out.stdout | lines | where {|l| $l != "" })
  let wants_paths = ($lines | any {|l| $l | str starts-with $marker })
  let candidates = (
    $lines
    | where {|l| not ($l | str starts-with $marker) }
    | each {|l|
      let parts = ($l | split row (char tab))
      {
        value: ($parts | get 0)
        description: (if ($parts | length) > 1 { $parts | get 1 } else { "" })
      }
    }
  )
  if ($candidates | is-empty) and $wants_paths { null } else { $candidates }
}

export def --env --wrapped main [command?: string@"nu-complete mise", --help, ...rest: string@"nu-complete mise"] {
  let commands = ["deactivate", "shell", "sh"]

  if ($command == null) {
    ^"/opt/homebrew/bin/mise"
  } else if ($command == "activate") {
    $env.MISE_SHELL = "nu"
  } else if ($command in $commands) {
    ^"/opt/homebrew/bin/mise" $command ...$rest
    | parse vars
    | update-env
  } else {
    ^"/opt/homebrew/bin/mise" $command ...$rest
  }
}

def --env mise_hook [] {
  ^"/opt/homebrew/bin/mise" hook-env -s nu
    | parse vars
    | update-env
}

