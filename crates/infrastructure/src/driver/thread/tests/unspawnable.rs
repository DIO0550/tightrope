use crate::driver::thread::{ThreadError, run_detached};
use std::env;
use std::io;
use std::process::Command;
use std::thread::Builder;

/// 子プロセスとして走っていることを示す環境変数の名前。
const PROBE_MARKER: &str = "TIGHTROPE_UNSPAWNABLE_PROBE";

/// スレッドの stack を確保できない `RUST_MIN_STACK` の値(2^48 バイト)。
const UNSPAWNABLE_MIN_STACK: &str = "281474976710656";

/// 子プロセスで走らせるテストの関数名。
const THIS_TEST_FUNCTION: &str = "test_run_detached_when_the_os_cannot_create_a_thread_holds_the_kind_and_message_spawning_returned";

#[test]
fn test_run_detached_when_the_os_cannot_create_a_thread_holds_the_kind_and_message_spawning_returned()
 {
    if env::var_os(PROBE_MARKER).is_some() {
        assert_not_spawned_holds_what_spawning_returned();
    } else {
        assert_passes_where_threads_cannot_be_created();
    }
}

fn assert_not_spawned_holds_what_spawning_returned() {
    let expected = Builder::new()
        .spawn(|| ())
        .expect_err("RUST_MIN_STACK が大きすぎてスレッドを起こせない");

    let result = run_detached(|| ());

    let Err(ThreadError::NotSpawned { kind, message }) = result else {
        panic!("起こせないときは NotSpawned になる: {result:?}");
    };
    assert_eq!(kind, expected.kind());
    assert_eq!(message, expected.to_string());
}

fn assert_passes_where_threads_cannot_be_created() {
    let this_module = module_path!()
        .strip_prefix(concat!(env!("CARGO_CRATE_NAME"), "::"))
        .expect("モジュールのパスは crate の名前で始まる");
    let this_test = format!("{this_module}::{THIS_TEST_FUNCTION}");
    let output = Command::new(env::current_exe().expect("テストの実行ファイルのパスを取れる"))
        .args(["--exact", &this_test])
        .env("RUST_MIN_STACK", UNSPAWNABLE_MIN_STACK)
        .env(PROBE_MARKER, "1")
        .output()
        .expect("テストの実行ファイルを子プロセスで走らせられる");

    let stdout = String::from_utf8_lossy(&output.stdout);
    let stderr = String::from_utf8_lossy(&output.stderr);
    let passed_in_child = output.status.success() && stdout.contains("1 passed");
    assert!(passed_in_child, "stdout:\n{stdout}\nstderr:\n{stderr}");
}

#[test]
fn test_thread_error_of_a_thread_not_created_displays_what_spawning_returned() {
    let error = ThreadError::NotSpawned {
        kind: io::ErrorKind::WouldBlock,
        message: "Resource temporarily unavailable (os error 11)".to_owned(),
    };

    assert_eq!(
        error.to_string(),
        "スレッドを起こせません: Resource temporarily unavailable (os error 11)"
    );
}
