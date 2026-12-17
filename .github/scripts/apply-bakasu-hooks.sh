#!/usr/bin/env bash
set -euo pipefail

python3 - <<'PY'
from pathlib import Path

def edit(path, old, new, marker):
    p = Path(path)
    s = p.read_text()
    if marker in s:
        print(f"[BakaSU] already patched: {path} ({marker})")
        return
    count = s.count(old)
    if count != 1:
        raise SystemExit(f"[BakaSU] expected one anchor in {path}, found {count}: {old[:100]!r}")
    p.write_text(s.replace(old, new, 1))
    print(f"[BakaSU] patched: {path} ({marker})")

# execveat hook: this 5.4 tree wraps __do_execve_file() in do_execveat_common().
edit("fs/exec.c",
"""static int do_execveat_common(int fd, struct filename *filename,
\t\t\t      struct user_arg_ptr argv,
\t\t\t      struct user_arg_ptr envp,
\t\t\t      int flags)
{
\treturn __do_execve_file(fd, filename, argv, envp, flags, NULL);
}""",
"""#ifdef CONFIG_KSU_MANUAL_HOOK
extern int ksu_handle_execveat(int *fd, struct filename **filename_ptr,
\t\t\t\tvoid *argv, void *envp, int *flags);
extern int ksu_handle_post_execveat(int *fd, struct filename **filename_ptr,
\t\t\t\tvoid *argv, void *envp, int *flags, int *retval);
#endif

static int do_execveat_common(int fd, struct filename *filename,
\t\t\t      struct user_arg_ptr argv,
\t\t\t      struct user_arg_ptr envp,
\t\t\t      int flags)
{
\tint retval;
#ifdef CONFIG_KSU_MANUAL_HOOK
\tksu_handle_execveat(&fd, &filename, &argv, &envp, &flags);
#endif
\tretval = __do_execve_file(fd, filename, argv, envp, flags, NULL);
#ifdef CONFIG_KSU_MANUAL_HOOK
\tksu_handle_post_execveat(&fd, &filename, &argv, &envp, &flags, &retval);
#endif
\treturn retval;
}""", "ksu_handle_post_execveat")

# stat hooks, including 64-bit stat64 return handling.
edit("fs/stat.c",
"""#ifdef __ARCH_WANT_OLD_STAT""",
"""#ifdef CONFIG_KSU_MANUAL_HOOK
extern int ksu_handle_stat(int *dfd, const char __user **filename_user,
\t\t\t   int *flags);
extern void ksu_handle_newfstat_ret(unsigned int *fd,
\t\t\t\t    struct stat __user **statbuf_ptr);
extern void ksu_handle_fstat64_ret(unsigned long *fd,
\t\t\t\t   struct stat64 __user **statbuf_ptr);
#endif

#ifdef __ARCH_WANT_OLD_STAT""", "ksu_handle_fstat64_ret")

edit("fs/stat.c",
"""\tstruct kstat stat;
\tint error;

\terror = vfs_fstatat(dfd, filename, &stat, flag);
\tif (error)
\t\treturn error;
\treturn cp_new_stat(&stat, statbuf);
}
#endif

SYSCALL_DEFINE2(newfstat""",
"""\tstruct kstat stat;
\tint error;

#ifdef CONFIG_KSU_MANUAL_HOOK
\tksu_handle_stat(&dfd, &filename, &flag);
#endif
\terror = vfs_fstatat(dfd, filename, &stat, flag);
\tif (error)
\t\treturn error;
\treturn cp_new_stat(&stat, statbuf);
}
#endif

SYSCALL_DEFINE2(newfstat""", "ksu_handle_stat(&dfd")

edit("fs/stat.c",
"""\tif (!error)
\t\terror = cp_new_stat(&stat, statbuf);

\treturn error;
}
#endif""",
"""\tif (!error)
\t\terror = cp_new_stat(&stat, statbuf);
#ifdef CONFIG_KSU_MANUAL_HOOK
\tksu_handle_newfstat_ret(&fd, &statbuf);
#endif

\treturn error;
}
#endif""", "ksu_handle_newfstat_ret(&fd")

edit("fs/stat.c",
"""\terror = vfs_fstatat(dfd, filename, &stat, flag);
\tif (error)
\t\treturn error;
\treturn cp_new_stat64(&stat, statbuf);
}
#endif /* __ARCH_WANT_STAT64 || __ARCH_WANT_COMPAT_STAT64 */""",
"""#ifdef CONFIG_KSU_MANUAL_HOOK
\tksu_handle_stat(&dfd, &filename, &flag);
#endif
\terror = vfs_fstatat(dfd, filename, &stat, flag);
\tif (error)
\t\treturn error;
\treturn cp_new_stat64(&stat, statbuf);
}
#endif /* __ARCH_WANT_STAT64 || __ARCH_WANT_COMPAT_STAT64 */""", "ksu_handle_stat64")

edit("fs/stat.c",
"""SYSCALL_DEFINE2(fstat64, unsigned long, fd, struct stat64 __user *, statbuf)
{
\tstruct kstat stat;
\tint error = vfs_fstat(fd, &stat);

\tif (!error)
\t\terror = cp_new_stat64(&stat, statbuf);

\treturn error;
}""",
"""SYSCALL_DEFINE2(fstat64, unsigned long, fd, struct stat64 __user *, statbuf)
{
\tstruct kstat stat;
\tint error = vfs_fstat(fd, &stat);

\tif (!error)
\t\terror = cp_new_stat64(&stat, statbuf);
#ifdef CONFIG_KSU_MANUAL_HOOK
\tksu_handle_fstat64_ret(&fd, &statbuf);
#endif

\treturn error;
}""", "ksu_handle_fstat64_ret(&fd")

# faccessat hook.
edit("fs/open.c",
"""SYSCALL_DEFINE3(faccessat, int, dfd, const char __user *, filename, int, mode)
{
\treturn do_faccessat(dfd, filename, mode);
}""",
"""#ifdef CONFIG_KSU_MANUAL_HOOK
extern int ksu_handle_faccessat(int *dfd, const char __user **filename_user,
\t\t\t\tint *mode, int *flags);
#endif

SYSCALL_DEFINE3(faccessat, int, dfd, const char __user *, filename, int, mode)
{
#ifdef CONFIG_KSU_MANUAL_HOOK
\tksu_handle_faccessat(&dfd, &filename, &mode, NULL);
#endif
\treturn do_faccessat(dfd, filename, mode);
}""", "ksu_handle_faccessat")

# sys_reboot hook.
edit("kernel/reboot.c",
"""/*
 * Reboot system call: for obvious reasons only root may call this,""",
"""#ifdef CONFIG_KSU_MANUAL_HOOK
extern int ksu_handle_sys_reboot(int magic1, int magic2, unsigned int cmd,
\t\t\t\t void __user **arg);
#endif

/*
 * Reboot system call: for obvious reasons only root may call this,""", "ksu_handle_sys_reboot")

edit("kernel/reboot.c",
"""\tchar buffer[256];
\tint ret = 0;

\t/* We only trust the superuser with rebooting the system. */""",
"""\tchar buffer[256];
\tint ret = 0;

#ifdef CONFIG_KSU_MANUAL_HOOK
\tksu_handle_sys_reboot(magic1, magic2, cmd, &arg);
#endif
\t/* We only trust the superuser with rebooting the system. */""", "ksu_handle_sys_reboot(magic1")

# The M52 defconfig already enables CONFIG_KALLSYMS_ALL, so the optional
# static SELinux symbol exports are not needed.
print("[BakaSU] manual hook integration completed")
PY
