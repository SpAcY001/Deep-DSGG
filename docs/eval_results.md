# STTran evaluation: paper vs our runs

## Paper targets (STTran, Action Genome)

From [baseline_reproduction.md](baseline_reproduction.md) section 10.

### With constraint

| Mode    | R@10  | R@20  | R@50  |
|---------|-------|-------|-------|
| PredCLS | 68.6  | 71.8  | 71.8  |
| SGCLS   | 46.4  | 47.5  | 47.5  |
| SGDET   | 25.2  | 34.1  | 37.0  |

### Semi constraint (R@20 only in paper table)

| Mode    | R@20 |
|---------|------|
| PredCLS | 83.1 |
| SGCLS   | 56.5 |
| SGDET   | 35.9 |

---

## Our results

### Checkpoint layout

Training saves to `-save_path` (default `data/`) as `model_0.tar` … `model_9.tar` with **no mode in the filename**. Sequential PredCLS → SGCLS → SGDET into the same dir leaves **only the last mode’s weights** on disk.

- **Current `data/`:** SGDET only (final run). Use `data/model_9.tar` for SGDET `test.py`.
- **PredCLS / SGCLS on disk:** Not present unless retrained with separate dirs (see below).

### PredCLS — With constraint (from training log, test split after epoch 9)

Source: `logs/slurm/sttran_predcls-24002.out` (same evaluator as `test.py` With block).

| Metric | Ours (epoch 9) | Paper |
|--------|----------------|-------|
| R@10   | 67.96          | 68.6  |
| R@20   | 71.09          | 71.8  |
| R@50   | (run test.py)  | 71.8  |

Semi/No constraint for PredCLS requires `test.py` with a PredCLS checkpoint → use [sttran_predcls_save.sbatch](../slurm/sttran_predcls_save.sbatch) then [sttran_test.sbatch](../slurm/sttran_test.sbatch).

### SGCLS — With constraint (from training log, test split after epoch 9)

Source: `logs/slurm/sttran_sgcls-24004.out`

| Metric | Ours (epoch 9) | Paper |
|--------|----------------|-------|
| R@10   | 45.77          | 46.4  |
| R@20   | 46.87          | 47.5  |
| R@50   | (run test.py)  | 47.5  |

### SGDET — With constraint (from training log, test split after epoch 9)

Source: `logs/slurm/sttran_sgdet-24005.out`

| Metric | Ours (epoch 9) | Paper |
|--------|----------------|-------|
| R@10   | 24.61          | 25.2  |
| R@20   | 33.41          | 34.1  |
| R@50   | 36.29          | 37.0  |

Full With/Semi/No from `test.py` for SGDET: see `logs/slurm/sttran_test-<jobid>.out`. Example submitted job: `25045` (parse when completed):

```bash
grep -A20 'with constraint' logs/slurm/sttran_test-25045.out
grep -A20 'semi constraint' logs/slurm/sttran_test-25045.out
grep -A20 'no constraint' logs/slurm/sttran_test-25045.out
```

Resubmit with live logging if the log stayed empty until exit (conda buffer); `sttran_test.sbatch` now uses `python -u test.py`.

After:

```bash
export STTRAN_MODE=sgdet
export STTRAN_MODEL_PATH=$HOME/projects/Deep-DSGG/external/STTran/data/model_9.tar
sbatch slurm/sttran_test.sbatch
```

Or: `bash scripts/submit_sttran_eval.sh`

---

## Getting full test.py metrics for all three modes

1. **Retrain PredCLS into `data_predcls/`** (optional but recommended for Semi/No and R@50):

   ```bash
   sbatch slurm/sttran_predcls_save.sbatch
   ```

2. **Retrain SGCLS into `data_sgcls/`** (after PredCLS save job if you want strict ordering):

   ```bash
   sbatch slurm/sttran_sgcls_save.sbatch
   ```

3. **Run evaluation** (GPU, same module as training):

   ```bash
   export AG_ROOT=$HOME/ag
   export STTRAN_MODE=predcls
   export STTRAN_MODEL_PATH=$HOME/projects/Deep-DSGG/external/STTran/data_predcls/model_9.tar
   sbatch slurm/sttran_test.sbatch
   # repeat for sgcls → data_sgcls/model_9.tar, sgdet → data/model_9.tar
   ```

One-shot helper:

```bash
bash scripts/submit_sttran_eval.sh           # SGDET test only
bash scripts/submit_sttran_eval.sh --all     # all modes if checkpoints exist
bash scripts/submit_sttran_eval.sh --retrain # queue PredCLS+SGCLS save jobs
```

---

## Summary

- **With constraint:** Our epoch-9 test-split numbers are within ~1 point of paper for PredCLS/SGCLS/SGDET; small gaps are expected (detector, seeds, hardware).
- **Semi/No:** Populate from `sttran_test-*.out` once jobs finish, or after retraining with separate `save_path` for PredCLS/SGCLS.
