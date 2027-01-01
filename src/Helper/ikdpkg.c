// root half of the deb install, the app runs as mobile and dpkg needs root
// usage: ikdpkg <path to a downloaded .deb>, dpkg output goes to stdout

#include "Core/ik_package.h"

#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <spawn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

// libproc.h is missing from the ios sdk
int proc_pidpath(int pid, void *buffer, uint32_t size);

static char *const kEnvironment[] = {"PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin", NULL};

static int run(char *const argv[], int output) {
	posix_spawn_file_actions_t actions;
	if (posix_spawn_file_actions_init(&actions)) return -1;
	pid_t pid = 0;
	int error = output >= 0 ? posix_spawn_file_actions_adddup2(&actions, output, STDOUT_FILENO) : 0;
	if (!error) error = posix_spawn(&pid, argv[0], &actions, NULL, argv, kEnvironment);
	posix_spawn_file_actions_destroy(&actions);
	if (error) {
		fprintf(stderr, "%s: %s\n", argv[0], strerror(error));
		return -1;
	}
	int status = 0;
	while (waitpid(pid, &status, 0) < 0)
		if (errno != EINTR) return -1;
	return WIFEXITED(status) ? WEXITSTATUS(status) : -1;
}

// any app runs as mobile, only ours may reach dpkg
static int called_by_app(void) {
	char parent[4 * PATH_MAX], real_parent[PATH_MAX], app[PATH_MAX];
	if (proc_pidpath(getppid(), parent, sizeof(parent)) <= 0) return 0;
	/* resolve paths first because Applications can be a symlink on stashed devices */
	if (!realpath(parent, real_parent) || !realpath("/Applications/iKlassikaExtra.app/IKClient", app)) return 0;
	return !strcmp(real_parent, app);
}

static int deb_header_ok(const char *path) {
	unsigned char header[72];
	int fd = open(path, O_RDONLY | O_NOFOLLOW);
	if (fd < 0) return 0;
	struct stat info;
	int ok = !fstat(fd, &info) && S_ISREG(info.st_mode) &&
		read(fd, header, sizeof(header)) == (ssize_t)sizeof(header) && ik_package_header(header, sizeof(header), true);
	close(fd);
	return ok;
}

// reads the Package field, empty on failure
static void package_name(char *path, char *name, size_t size) {
	name[0] = 0;
	int ends[2];
	if (pipe(ends)) return;
	// one short line fits in the pipe buffer, so waiting before reading cannot block
	char *const argv[] = {"/usr/bin/dpkg-deb", "-f", path, "Package", NULL};
	int status = run(argv, ends[1]);
	close(ends[1]);
	ssize_t count = status ? 0 : read(ends[0], name, size - 1);
	close(ends[0]);
	name[count > 0 ? count : 0] = 0;
	name[strcspn(name, "\r\n")] = 0;
	// a leading dash would reach dpkg as an option
	if (name[0] == '-') name[0] = 0;
}

int main(int argc, char **argv) {
	if (argc != 2 || !called_by_app()) {
		fprintf(stderr, "ikdpkg: refused\n");
		return 64;
	}
	char path[PATH_MAX], directory[PATH_MAX];
	if (!realpath(argv[1], path) || !realpath("/var/mobile/Media/Downloads/iKlassikaExtra", directory) ||
		!ik_package_in_directory(path, directory) || !deb_header_ok(path)) {
		fprintf(stderr, "ikdpkg: not a downloaded deb\n");
		return 65;
	}
	if (setgid(0) || setuid(0)) {
		fprintf(stderr, "ikdpkg: no root: %s\n", strerror(errno));
		return 77;
	}
	// dpkg writes its errors to stderr, the app reads one stream
	if (dup2(STDOUT_FILENO, STDERR_FILENO) < 0) return 71;

	char name[256];
	package_name(path, name, sizeof(name));
	if (!name[0]) {
		printf("ikdpkg: no package name\n");
		return 65;
	}
	char *const query[] = {"/usr/bin/dpkg", "-s", name, NULL};
	int quiet = open("/dev/null", O_WRONLY);
	int known = quiet >= 0 && run(query, quiet) == 0;
	if (quiet >= 0) close(quiet);

	char *const install[] = {"/usr/bin/dpkg", "-i", path, NULL};
	if (!run(install, -1)) return 0;
	// a new package with missing dependencies stays half installed and blocks cydia
	if (!known) {
		char *const remove[] = {"/usr/bin/dpkg", "-r", name, NULL};
		if (run(remove, -1)) printf("ikdpkg: %s stays unconfigured\n", name);
	}
	return 1;
}
