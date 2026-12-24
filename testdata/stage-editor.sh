# Zhex imports siblings. Give the test editor its own copy in the test folder.
set -eu
cp testdata/test-editor.zhex.in "$1/test-editor.zhex"
cp agent.zhex checks.zhex checkout.zhex endpoint.zhex executor.zhex harness.zhex job.zhex known.zhex live.zhex loop.zhex memory.zhex pool.zhex project.zhex prompt.zhex review.zhex reviewer.zhex scripted.zhex serve.zhex skills.zhex task.zhex ticket.zhex "$1/"
