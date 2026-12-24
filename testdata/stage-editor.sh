# Zhex imports siblings. Give the test editor its own copy in the test folder.
set -eu
cp testdata/test-editor.zhex.in "$1/test-editor.zhex"
cp agent.zhex chat-worker.zhex chat.zhex checks.zhex endpoint.zhex executor.zhex harness.zhex job.zhex known.zhex live.zhex loop.zhex memory.zhex pool.zhex prompt.zhex screen.zhex scripted.zhex serve.zhex skills.zhex task.zhex "$1/"
