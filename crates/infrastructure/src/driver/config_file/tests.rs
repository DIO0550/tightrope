use crate::driver::config_file::{ConfigFileError, config_text_of};
use std::error::Error;
use std::fs;
use std::io;
use std::path::PathBuf;

/// `tests/fixtures/config/` 配下のディレクトリ。マニフェストの位置から組み立てる。
fn fixture(name: &str) -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR"))
        .join("tests/fixtures/config")
        .join(name)
}

#[test]
fn test_config_text_of_a_directory_as_the_file_holds_the_kind_reading_it_returned() {
    let root = fixture("directory");
    let expected = fs::read_to_string(root.join("tightrope.toml"))
        .expect_err("ディレクトリは文字列として読めない")
        .kind();

    let result = config_text_of(&root);

    let Err(ConfigFileError::FileUnreadable { kind, .. }) = result else {
        panic!("読めない設定は FileUnreadable になる: {result:?}");
    };
    assert_eq!(kind, expected);
}

#[test]
fn test_config_text_of_a_file_not_in_utf8_holds_the_invalid_data_kind() {
    let root = fixture("not-utf8");

    let result = config_text_of(&root);

    let Err(ConfigFileError::FileUnreadable { kind, .. }) = result else {
        panic!("UTF-8 でない設定は FileUnreadable になる: {result:?}");
    };
    assert_eq!(kind, io::ErrorKind::InvalidData);
}

#[test]
fn test_config_file_error_of_an_unreadable_file_displays_what_reading_it_returned() {
    let root = fixture("directory");
    let read_message = fs::read_to_string(root.join("tightrope.toml"))
        .expect_err("ディレクトリは文字列として読めない")
        .to_string();

    let error = config_text_of(&root).expect_err("ディレクトリの設定は読めない");

    assert_eq!(error.to_string(), read_message);
}

#[test]
fn test_config_file_error_of_an_unreadable_file_can_be_used_as_a_std_error() {
    let root = fixture("directory");
    let error = config_text_of(&root).expect_err("ディレクトリの設定は読めない");
    let displayed = error.to_string();

    let as_std_error: &dyn Error = &error;

    assert_eq!(as_std_error.to_string(), displayed);
}
