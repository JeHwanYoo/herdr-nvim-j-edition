//! The TUI follows the focused repository on reopen unless the user
//! changed directories in nvim. The app uses the exact pane directory
//! instead (app::sidebar::nvim_folder and daemon::change_dir).

use std::path::{Path, PathBuf};
use std::time::Duration;

use crate::{config, daemon};

/// The folder the tab's nvim opens in from `cwd`: its repo's top, else
/// `cwd`. The repo, not the folder: a shell that did `cd src` would otherwise
/// root the tab's nvim, which lives as long as the tab, in `src`.
pub(crate) fn folder(cwd: &Path) -> PathBuf {
    crate::gitscan::toplevel(cwd).unwrap_or_else(|| cwd.to_path_buf())
}

/// How long the tab's running nvim gets to take a new aim.
const AIM_WITHIN: Duration = Duration::from_secs(2);

/// The person opens `tab`'s nvim from `cwd`: its running daemon is aimed at
/// [`folder`] (`aim.lua` decides whether its cwd moves). One that isn't
/// running starts there anyway; one that doesn't answer keeps its folder
/// (best-effort: the open goes on).
pub(crate) fn reaim(tab: &str, cwd: &Path) {
    let socket = daemon::registry::socket_path(tab);
    if !socket.exists() {
        return;
    }
    let expr = format!(
        "luaeval(\"require('herdr-nvim.aim').aim(_A)\", {})",
        daemon::vim_string_literal(&folder(cwd).to_string_lossy())
    );
    let _ = daemon::remote_expr_within(&socket, &expr, &config::load().sidebar, AIM_WITHIN);
}

#[cfg(test)]
mod tests {
    use super::*;

    // A tab's nvim opens in the repo the person is in, whichever folder of
    // it they are in; outside a repo, in that folder.
    #[test]
    fn nvim_opens_in_the_repo_the_person_is_in() {
        let base = std::env::temp_dir().join(format!("hnv-aim-{}", std::process::id()));
        let repo = base.join("repo");
        let plain = base.join("plain");
        std::fs::create_dir_all(repo.join("src/deep")).unwrap();
        std::fs::create_dir_all(&plain).unwrap();
        let git = std::process::Command::new("git")
            .args(["init", "-q"])
            .arg(&repo)
            .status()
            .unwrap();
        assert!(git.success());
        let real = |p: &Path| std::fs::canonicalize(p).unwrap();
        assert_eq!(real(&folder(&repo.join("src/deep"))), real(&repo));
        assert_eq!(real(&folder(&repo)), real(&repo));
        assert_eq!(real(&folder(&plain)), real(&plain));
        std::fs::remove_dir_all(&base).unwrap();
    }
}
