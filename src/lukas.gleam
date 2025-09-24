import argv

import gleam/erlang/process.{type Subject}
import gleam/float
import gleam/int
import gleam/io
import gleam/list
import gleam/option
import gleam/otp/actor
import gleam/pair

//-----------------------------------Worker---------------------------------------

pub type WorkerMsg {
  ComputeRange(Int, Int, Int, Subject(BossMsg))
}

pub fn worker_handle(_state: Nil, msg: WorkerMsg) -> actor.Next(Nil, WorkerMsg) {
  case msg {
    ComputeRange(start, stop, k, boss) -> {
      list.range(start, stop)
      |> list.each(fn(n) {
        let sum = calculate(n, k)
        case is_square(sum) {
          True -> actor.send(boss, Found(n))
          False -> Nil
        }
      })
      actor.send(boss, WorkerDone)
      actor.continue(Nil)
    }
  }
}

pub fn calculate(n: Int, k: Int) -> Int {
  list.range(n, n + k - 1)
  |> list.map(fn(x) { x * x })
  |> list.fold(0, fn(acc, x) { acc + x })
}

pub fn is_square(x: Int) -> Bool {
  case int.square_root(x) {
    Ok(r) -> float.floor(r) == r
    Error(_) -> False
  }
}

//-----------------------------------Boss---------------------------------------

pub type BossMsg {
  Found(Int)
  Start(Int, Int, Subject(MainMsg), Subject(BossMsg))
  WorkerDone
}

pub type MainMsg {
  AllDone(List(Int))
  Get(Subject(List(Int)))
}

pub type BossState {
  Collecting(Int, Int, List(Int), Subject(MainMsg))
}

pub fn boss_handle(
  workers: List(Subject(WorkerMsg)),
  state: BossState,
  msg: BossMsg,
) -> actor.Next(BossState, BossMsg) {
  case msg {
    Start(n, k, main_subject, boss_subject) -> {
      let u = list.length(workers)
      let chunk = n / u
      let remainder = n % u
      workers
      |> list.index_map(fn(w, i) {
        let start = i * chunk + 1
        let stop = case i == { u - 1 } {
          True -> { i + 1 } * chunk + remainder
          False -> { i + 1 } * chunk
        }
        actor.send(w, ComputeRange(start, stop, k, boss_subject))
      })

      actor.continue(Collecting(u, 0, [], main_subject))
    }
    Found(n) -> {
      case state {
        Collecting(total, done, results, main_subject) ->
          actor.continue(Collecting(total, done, [n, ..results], main_subject))
      }
    }
    WorkerDone -> {
      case state {
        Collecting(total, done, results, main_subject) -> {
          let done_now = done + 1
          case done_now == total {
            True -> {
              actor.send(main_subject, AllDone(results))
              actor.continue(state)
            }
            False -> {
              actor.continue(Collecting(total, done_now, results, main_subject))
            }
          }
        }
      }
    }
  }
}

//-----------------------------------Main---------------------------------------

pub fn main() {
  case argv.load().arguments {
    [n_str, k_str] -> {
      let assert Ok(n) = int.parse(n_str)
      let assert Ok(k) = int.parse(k_str)
      process(n, k)
    }
    _ -> panic as "Usage: gleam run <n> <k>"
  }
}

pub fn process(n: Int, k: Int) {
  let u = 500
  //Main subject
  let assert Ok(main) =
    actor.new(#([], option.None))
    |> actor.on_message(fn(state, msg) {
      case msg {
        AllDone(results) -> {
          case pair.second(state) {
            option.Some(reply_to) -> actor.send(reply_to, results)
            _ -> Nil
          }
          actor.continue(#(results, pair.second(state)))
        }
        Get(reply_to) -> {
          case pair.first(state) {
            [] -> {
              actor.continue(#(pair.first(state), option.Some(reply_to)))
            }
            _ -> {
              actor.send(reply_to, pair.first(state))
              actor.continue(#(pair.first(state), option.Some(reply_to)))
            }
          }
        }
      }
    })
    |> actor.start

  let workers =
    list.range(1, u)
    |> list.map(fn(_) {
      let assert Ok(worker) =
        actor.new(Nil)
        |> actor.on_message(worker_handle)
        |> actor.start
      worker.data
    })

  let assert Ok(boss) =
    actor.new(Collecting(0, 0, [], main.data))
    |> actor.on_message(fn(state, msg) { boss_handle(workers, state, msg) })
    |> actor.start

  actor.send(boss.data, Start(n, k, main.data, boss.data))
  let results = actor.call(main.data, 10_000, Get)
  list.each(results, fn(n) {
    n
    |> int.to_string
    |> io.println
  })
}
