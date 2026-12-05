use crate::driver::thread::run_detached;
use std::sync::mpsc;
use std::thread;
use std::time::Duration;

/// 仕事が呼んだ側の合図を待つ上限。上限までに合図が届かなければ、仕事は届かなかったと送り返す。
const GO_SIGNAL_TIMEOUT: Duration = Duration::from_secs(10);

#[test]
fn test_run_detached_runs_the_task_on_a_thread_other_than_the_caller() {
    let (sender, receiver) = mpsc::channel();

    let spawned = run_detached(move || {
        sender
            .send(thread::current().id())
            .expect("受け手は待っている");
    });

    assert!(spawned.is_ok(), "スレッドを起こせる: {spawned:?}");
    let task_thread = receiver.recv().expect("仕事はスレッドの id を送る");
    assert_ne!(task_thread, thread::current().id());
}

#[test]
fn test_run_detached_returns_before_the_task_finishes() {
    let (go_sender, go_receiver) = mpsc::channel::<()>();
    let (report_sender, report_receiver) = mpsc::channel();

    run_detached(move || {
        let received_go = go_receiver.recv_timeout(GO_SIGNAL_TIMEOUT).is_ok();
        report_sender.send(received_go).expect("受け手は待っている");
    })
    .expect("スレッドを起こせる");

    let go_sent = go_sender.send(()).is_ok();

    let received_go = report_receiver
        .recv()
        .expect("仕事は合図を受け取れたかを送る");

    let task_waited_for_the_caller = go_sent && received_go;
    assert!(
        task_waited_for_the_caller,
        "仕事は、呼んだ側が返った後に送った合図を受け取る(送れた: {go_sent} / 受け取れた: {received_go})"
    );
}

#[test]
fn test_run_detached_of_a_task_that_panics_disconnects_the_sender_it_held() {
    let (sender, receiver) = mpsc::channel::<()>();

    run_detached(move || {
        let _held = sender;
        panic!("仕事が panic する");
    })
    .expect("スレッドを起こせる");

    assert!(receiver.recv().is_err());
}
