# Task 6: CI/CD Pipeline Explanation

The CI pipeline is defined in [.github/workflows/test.yml](.github/workflows/test.yml). It runs automatically on push and pull request events.

Pipeline stages:

1. Checkout
The workflow checks out the repository source code.

2. Foundry setup
Foundry is installed using the official action so CI environment can run `forge` commands.

3. Compilation
`forge build` compiles all contracts and fails fast on syntax or type issues.

4. Testing
`forge test -vv` runs the complete test suite. If fork tests are present, the workflow uses `MAINNET_RPC_URL` from GitHub Secrets.

5. Gas report
`forge test --gas-report` generates a gas usage report for contract operations. The output is saved to `gas-report.txt` and uploaded as a workflow artifact.

6. Static analysis (Slither)
Slither is executed as a security analysis stage. It checks for common Solidity vulnerabilities and code-quality risks.

Why this pipeline is useful:

- It enforces automatic verification on every code change.
- It catches compilation, testing, and security issues early.
- It gives gas visibility for optimization and performance tracking.

Required secret:

- `MAINNET_RPC_URL` should be configured in GitHub repository secrets for fork-based tests.
