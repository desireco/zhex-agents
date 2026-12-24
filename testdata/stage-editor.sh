# Zhex imports siblings. Give the test editor its own copy in the test folder.
set -eu
cp testdata/test-editor.zhex.in "$1/test-editor.zhex"
cp agent.zhex endpoint.zhex executor.zhex harness.zhex prompt.zhex known.zhex live.zhex memory.zhex sandbox.zhex serve.zhex skills.zhex task.zhex "$1/"
