use super::fixture::fixture;
use crate::driver::filesystem::{CodebaseError, typescript_paths_of};
use std::error::Error;
use std::io;

#[test]
fn test_typescript_paths_of_a_missing_root_reports_the_root_as_unreadable() {
    let root = fixture("missing");

    let result = typescript_paths_of(&root);

    let Err(CodebaseError::DirectoryUnreadable { directory, .. }) = result else {
        panic!("存在しない根は DirectoryUnreadable になる");
    };
    assert_eq!(directory, root, "受け取った根をそのまま持つ");
}

#[test]
fn test_typescript_paths_of_a_file_as_the_root_reports_the_root_as_unreadable() {
    let root = fixture("extensions/a.ts");

    let result = typescript_paths_of(&root);

    let Err(CodebaseError::DirectoryUnreadable { directory, .. }) = result else {
        panic!("ディレクトリでない根は DirectoryUnreadable になる");
    };
    assert_eq!(directory, root, "受け取った根をそのまま持つ");
}

#[test]
fn test_codebase_error_of_a_missing_root_displays_the_root() {
    let root = fixture("missing");

    let error = typescript_paths_of(&root).expect_err("存在しない根は走査できない");

    let message = error.to_string();
    assert!(
        message.contains(&root.display().to_string()),
        "読めなかったディレクトリが文に出ていない: {message}"
    );
}

#[test]
fn test_codebase_error_of_a_missing_root_holds_the_not_found_kind() {
    let root = fixture("missing");

    let result = typescript_paths_of(&root);

    let Err(CodebaseError::DirectoryUnreadable { kind, .. }) = result else {
        panic!("存在しない根は DirectoryUnreadable になる");
    };
    assert_eq!(kind, io::ErrorKind::NotFound);
}

#[test]
fn test_codebase_error_of_a_file_as_the_root_holds_the_kind_reading_it_returned() {
    let root = fixture("extensions/a.ts");
    let expected = std::fs::read_dir(&root)
        .expect_err("ファイルはディレクトリとして読めない")
        .kind();

    let result = typescript_paths_of(&root);

    let Err(CodebaseError::DirectoryUnreadable { kind, .. }) = result else {
        panic!("ディレクトリでない根は DirectoryUnreadable になる");
    };
    assert_eq!(kind, expected);
}

#[test]
fn test_codebase_error_of_a_missing_root_displays_why_the_root_could_not_be_read() {
    let root = fixture("missing");
    let read_dir_message = std::fs::read_dir(&root)
        .expect_err("存在しない根は読めない")
        .to_string();

    let error = typescript_paths_of(&root).expect_err("存在しない根は走査できない");

    let message = error.to_string();
    assert!(
        message.contains(&read_dir_message),
        "読めなかった理由({read_dir_message})が文に出ていない: {message}"
    );
}

#[test]
fn test_codebase_error_of_a_missing_root_can_be_used_as_a_std_error() {
    let root = fixture("missing");
    let error = typescript_paths_of(&root).expect_err("存在しない根は走査できない");
    let displayed = error.to_string();

    let as_std_error: &dyn Error = &error;

    assert_eq!(as_std_error.to_string(), displayed);
}
