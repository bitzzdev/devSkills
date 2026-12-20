function skill --description 'Refresh skills from the devsk checkout'
    argparse 'c/clone' 'p/pull' -- $argv
    or return 1
    if set -q _flag_clone; or set -q _flag_pull
        pull_agent_skills $argv
        return $status
    end
    echo 'Usage: skill -p (refresh installed skills from devsk origin)'
    return 1
end
