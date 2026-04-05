# Task 6 GitHub Setup (Run CI)

## 1) Initialize local git repository

```bash
git init
git add .
git commit -m "Assignment: tasks 1,2,3,5,6"
```

## 2) Create repository on GitHub

Create a new empty repository in GitHub UI, for example: `block2-defi-assignment`.
Do not add README/.gitignore/license in UI for this first push.

## 3) Connect local project to GitHub remote

Replace placeholders below with your GitHub username and repo name:

```bash
git remote add origin https://github.com/<your-username>/<your-repo>.git
git branch -M main
git push -u origin main
```

## 4) Add GitHub Actions secret for fork tests

In GitHub repository:

- Settings -> Secrets and variables -> Actions
- New repository secret
- Name: `MAINNET_RPC_URL`
- Value: your Alchemy mainnet RPC URL

## 5) Trigger CI pipeline

Push any small change:

```bash
git add .
git commit -m "chore: trigger CI"
git push
```

## 6) Verify workflow run

Open:

- Actions tab in GitHub
- Workflow: `Smart Contracts CI`

Expected stages:

- Install Foundry
- Compile Contracts
- Run Tests
- Generate Gas Report
- Run Slither Analysis

Gas report is available in workflow artifacts as `gas-report`.
