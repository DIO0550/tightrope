//! 走査の根に置く `tightrope.toml` の中身を、解釈せずに文字列のまま読む。

use std::error::Error;
use std::fmt;
use std::fs;
use std::io;
use std::path::Path;

const CONFIG_FILE_NAME: &str = "tightrope.toml";

/// 走査の根 `root` に置かれた `tightrope.toml` の中身を読む。
///
/// `root` は存在するディレクトリであること。根が無いときも、ファイルが無いときと同じ
/// `Ok(None)` になる。
///
/// ファイルが無いときは `Ok(None)` を返す。シンボリックリンクは辿って読み、リンク先が無い
/// 壊れたリンクも `NotFound` になるので無いとして扱う。
///
/// # Errors
///
/// `NotFound` 以外の理由で設定ファイルのパスを読めなかったとき(ディレクトリである・権限が
/// 無い・UTF-8 でない等)に [`ConfigFileError::FileUnreadable`] を返す。
pub fn config_text_of(root: &Path) -> Result<Option<String>, ConfigFileError> {
    match fs::read_to_string(root.join(CONFIG_FILE_NAME)) {
        Ok(text) => Ok(Some(text)),
        Err(error) if error.kind() == io::ErrorKind::NotFound => Ok(None),
        Err(error) => Err(ConfigFileError::FileUnreadable {
            kind: error.kind(),
            message: error.to_string(),
        }),
    }
}

/// `tightrope.toml` を読めなかった理由。
#[derive(Debug)]
pub enum ConfigFileError {
    /// `NotFound` 以外の理由で設定ファイルのパスを読めなかった(ディレクトリである・権限が無い・
    /// UTF-8 でない等)。
    FileUnreadable {
        /// 読もうとして返ったエラーの種類。
        kind: io::ErrorKind,
        /// 読もうとして返ったエラーの文。
        message: String,
    },
}

impl fmt::Display for ConfigFileError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::FileUnreadable { message, .. } => {
                write!(formatter, "{message}")
            }
        }
    }
}

impl Error for ConfigFileError {}

#[cfg(test)]
mod tests;
