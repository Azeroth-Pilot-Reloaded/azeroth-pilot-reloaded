"""Automation script tests."""

import os
from unittest.mock import patch


def patch_environment(**values):
    # Restoring os.environ in place can drop empty values from Windows child processes.
    return patch.object(os, "environ", {**os.environ, **values})
