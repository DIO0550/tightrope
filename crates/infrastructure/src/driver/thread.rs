//! スレッドを起こす。
//!
//! スレッドを起こす I/O の境界（rules/coding.md「I/O を持ってよい場所」）。

use std::error::Error;
use std::fmt;
use std::io;
use std::thread::Builder;

/// 渡した仕事を、新しく起こしたスレッドで走らせる。仕事の終わりは待たずに返る。
///
/// `task` は起こしたスレッドで走らせる仕事。起こしたスレッドを待つ手段は返さない。仕事の結果や終わりを受け取るには、
/// 仕事の中から [`std::sync::mpsc`] で送る。仕事が panic すると、仕事が持っていた送り手は捨てられ、ほかに送り手が
/// 無ければ受け手の `recv` は `Err` を返す。仕事が何も送らずに正常に終わったときも同じ `Err` になり、panic の理由は
/// 呼んだ側へ届かない。理由付きで受け取るには、仕事の中で `Result` を送る。
///
/// # Errors
///
/// OS がスレッドを作れなかったとき([`ThreadError::NotSpawned`])。
pub fn run_detached(task: impl FnOnce() + Send + 'static) -> Result<(), ThreadError> {
    Builder::new()
        .spawn(task)
        .map(|_detached| ())
        .map_err(|cause| ThreadError::NotSpawned {
            kind: cause.kind(),
            message: cause.to_string(),
        })
}

/// スレッドを起こせなかった理由。
#[derive(Debug)]
pub enum ThreadError {
    /// OS がスレッドを作れなかった。
    NotSpawned {
        /// 起こそうとして返ったエラーの種類。
        kind: io::ErrorKind,
        /// 起こそうとして返ったエラーの文。
        message: String,
    },
}

impl fmt::Display for ThreadError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::NotSpawned { message, .. } => {
                write!(formatter, "スレッドを起こせません: {message}")
            }
        }
    }
}

impl Error for ThreadError {}

#[cfg(test)]
mod tests;
