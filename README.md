# lukas

## 1. Problem Definition

This project focuses on the problem of finding perfect squares that are sums of consecutive squares. The task is to use Gleam’s actor model to solve the problem efficiently, scaling across multiple cores.

Input:
Two numbers N and k where:
  𝑁 : Maximum starting number
  𝑘 : Length of the consecutive sequence

Output:
All starting numbers (between 1 and N) where the sum of squares of 𝑘 consecutive integers is itself a perfect square.

## Approach
The solution is implemented using Gleam’s OTP actor system.

- **Worker actors**: Each worker receives a range of numbers and checks if the sum of 𝑘 consecutive squares is a perfect square.
- **Boss actor**: Divides the work into chunks, assigns them to workers, and collects results.
- **Main actor**: Waits for results from the boss and sends the result back to main.

Work distribution is parameterized by work unit size, which controls the number of sub-problems assigned to each worker per request.

### Details

This program finds **perfect squares that are sums of `k` consecutive squares** of integers starting from 1 up to `N`. The implementation is built using **Gleam** and the **actor model**, enabling parallel computation for better performance on multi-core machines.

1. **Input:**  
   The program starts by taking `N` and `k` as command-line inputs.  

2. **Actor Model Structure:**  
   The program uses three types of actors:

   - **Worker Actors:** Perform the computational work. Each worker receives a range of numbers and determines if the sum of squares for sequences of length `k` is itself a perfect square.  
   - **Boss Actor:** Divides the work among worker actors, receives results from them, and keeps track of completed tasks.  
   - **Main Actor:** Collects the final results from the boss and sends them back to the main program for output.

3. **Work Distribution:**  
   The number of worker actors is defined by the variable `u`. Once the boss actor is created, it divides the full range of numbers `[1, N]` into chunks and sends each worker a **ComputeRange** message containing the range they should process.

4. **Worker Processing:**  
   Each worker:

   - Iterates through its assigned range.  
   - Computes the sum of squares for sequences of length `k` starting at each number.  
   - Checks if the sum is a perfect square.  
   - Sends `Found(n)` to the boss for each number `n` that satisfies the condition.  
   - After completing its range, sends `WorkerDone` to the boss.

5. **Boss Collection:**  
   The boss:

   - Receives all `Found(n)` messages from workers and appends them to a results list.  
   - Tracks completion using `WorkerDone` messages.  
   - Once all workers have finished, sends the collected results to the main actor.

6. **Main Actor and Output:**  
   The main actor receives results from the boss and forwards them to the main program.  
   Finally, the main program prints each solution on a separate line in the required format.

### Summary

The actor model ensures **Parallel computation:** where multiple worker actors compute simultaneously.

## Work Unit Size

Chosen work unit size: 2000

Reasoning: I experimented with different values and observed real time vs CPU time ratios. The chosen value gave the best results. For the problem with N=1000,000 and k=4, this meant using 500 worker actors.

## Result of running `lukas 1000000 4`

No value was output in this case. The time analysis is as follows.

## Time Analysis

- **REAL TIME**: 0.475s
- **CPU TIME**: 1.67s
- **Ratio (CPU time / Real time)**: 3.45
The time analysis shows 345% CPU efficiency for lukas 1000000 4
When run for N=10000000 and k=4, the observed CPU efficiency was 613%
(The device this code was run on has 4 cores with 2 threads each)

![CPU efficiency](<lukas 1000000 4.jpg>)

## Largest Problem Solved

The largest problem successfully completed With a timeout of 10,000 ms (10s) was `(10000000 50)`

![Largest Problem Solved](<lukas 10000000 50.jpg>)

CPU efficiency is seen as 715%

## How to run

gleam build
gleam run -m gleescript
lukas 1000000 4   
