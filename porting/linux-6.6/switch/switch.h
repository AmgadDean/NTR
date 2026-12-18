/* SPDX-License-Identifier: GPL-2.0 */
/*
 * Android switch class compatibility interface.
 *
 * Keep the sysfs and uevent ABI used by Samsung userspace:
 *   /sys/class/switch/<name>/{name,state}
 *   SWITCH_NAME=<name>, SWITCH_STATE=<state>
 */
#ifndef _LINUX_SWITCH_H
#define _LINUX_SWITCH_H

#include <linux/device.h>
#include <linux/mutex.h>
#include <linux/types.h>

struct switch_dev {
	const char *name;
	struct device *dev;
	int index;
	int state;

	ssize_t (*print_name)(struct switch_dev *sdev, char *buf);
	ssize_t (*print_state)(struct switch_dev *sdev, char *buf);

	/* Protect state changes and the matching change uevent. */
	struct mutex lock;
};

struct gpio_switch_platform_data {
	const char *name;
	unsigned int gpio;
	const char *name_on;
	const char *name_off;
	const char *state_on;
	const char *state_off;
};

int switch_dev_register(struct switch_dev *sdev);
void switch_dev_unregister(struct switch_dev *sdev);
int switch_get_state(struct switch_dev *sdev);
void switch_set_state(struct switch_dev *sdev, int state);

#endif /* _LINUX_SWITCH_H */
