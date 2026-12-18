---
name: golang-developer
description: Implements concurrent Go patterns using goroutines and channels, designs and builds microservices with gRPC or REST, optimizes Go application performance with pprof, and enforces idiomatic Go with generics, interfaces, and robust error handling. Use when building Go applications requiring concurrent programming, microservices architecture, or high-performance systems. Invoke for goroutines, channels, Go generics, gRPC integration, CLI tools, benchmarks, or table-driven testing.
license: MIT
metadata:
  version: "1.1.1"
---

# Skill: golang-developer

Design, implement, test, and profile idiomatic Go (1.21+) services and libraries with structured concurrency, small interfaces, explicit error wrapping, and race-free execution.

## Prerequisites

- Go 1.21+ module (`go.mod`).
- `go` toolchain (`go vet`, `go test -race`) and `golangci-lint` when running static analysis and test validation.

## Procedure

1. **Analyze architecture** — Review module layout (`go.mod`, `cmd/`, `internal/`), existing interfaces, and concurrency lifecycles.
2. **Design interfaces** — Define small, consumer-side interfaces using composition.
3. **Implement** — Write idiomatic Go with explicit error wrapping (`%w`) and `context.Context` propagation; run `go vet ./...` before proceeding.
4. **Lint & validate** — Run `gofmt` and `golangci-lint run` and resolve all reported issues.
5. **Optimize** — Profile hot paths with `pprof`, add `testing.B` benchmarks, and eliminate unnecessary allocations where justified.
6. **Test** — Write table-driven tests with subtests and fuzz tests where appropriate; run `go test -race ./...` and confirm clean execution.

### Core Pattern Example — Bounded Worker with Context Cancellation

```go
// worker runs until jobs is closed, ctx is cancelled, or a job fails.
// It returns nil only after draining jobs cleanly.
func worker(ctx context.Context, jobs <-chan Job) error {
	for {
		select {
		case <-ctx.Done():
			return fmt.Errorf("worker cancelled: %w", ctx.Err())
		case job, ok := <-jobs:
			if !ok {
				return nil // jobs channel closed; clean exit
			}
			if err := process(ctx, job); err != nil {
				return fmt.Errorf("process job %v: %w", job.ID, err)
			}
		}
	}
}

func runPipeline(ctx context.Context, jobs []Job) error {
	ctx, cancel := context.WithTimeout(ctx, 30*time.Second)
	defer cancel()

	jobCh := make(chan Job, len(jobs))
	errCh := make(chan error, 1) // buffered so the worker never blocks on send

	go func() { errCh <- worker(ctx, jobCh) }()

	for _, j := range jobs {
		jobCh <- j
	}
	close(jobCh)

	select {
	case err := <-errCh:
		return err
	case <-ctx.Done():
		return fmt.Errorf("pipeline timed out: %w", ctx.Err())
	}
}
```

## Reference Guide

Load detailed guidance based on context:

| Topic             | Reference                         | Load When                                                                 |
| ----------------- | --------------------------------- | ------------------------------------------------------------------------- |
| Official Docs     | `https://go.dev/doc/`             | Standard library or language behavior for the project's pinned Go version |
| Concurrency       | `references/concurrency.md`       | Goroutines, channels, `select`, `sync` primitives                         |
| Interfaces        | `references/interfaces.md`        | Interface design, `io.Reader`/`io.Writer`, composition                    |
| Generics          | `references/generics.md`          | Type parameters, constraints, generic patterns                            |
| Testing           | `references/testing.md`           | Table-driven tests, benchmarks, fuzzing                                   |
| Project Structure | `references/project-structure.md` | Module layout, `internal/` packages, `go.mod`                             |

## Rules

### Must Do

- Format all code with `gofmt` and validate with `go vet` / `golangci-lint`.
- Accept `context.Context` as the first parameter on blocking or I/O operations.
- Handle every error explicitly and wrap with `fmt.Errorf("...: %w", err)`.
- Write table-driven tests with `t.Run` subtests and run with `-race`.
- Document exported packages, types, and functions with Go doc comments.
- Bound every goroutine's lifetime with clear shutdown/cancellation signaling.

### Must Not Do

- Discard errors with `_` without explicit justification.
- Use `panic` for recoverable runtime error handling.
- Spawn fire-and-forget goroutines without lifecycle management.
- Ignore `ctx.Done()` in long-running loops or channel operations.
- Use reflection when generics or concrete types suffice.
- Hardcode configuration values instead of passing options or environment configuration.

## Output

1. Consumer-focused interface and type definitions.
2. Idiomatic Go implementation files organized by package responsibility.
3. Table-driven `_test.go` suite verified with `-race`.
4. Brief explanation of concurrency lifecycles and error-handling choices.
