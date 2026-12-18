// SPDX-License-Identifier: GPL-2.0
/*
 * Android switch class compatibility provider.
 *
 * Preserves the legacy Android sysfs and uevent ABI while using Linux 6.6
 * device/class APIs and safe registration/unregistration error handling.
 */
#include <linux/device.h>
#include <linux/gfp.h>
#include <linux/err.h>
#include <linux/init.h>
#include <linux/kernel.h>
#include <linux/module.h>
#include <linux/mutex.h>
#include <linux/slab.h>
#include <linux/switch.h>

static struct class *switch_class;
static atomic_t switch_device_count = ATOMIC_INIT(0);
static DEFINE_MUTEX(switch_class_lock);

static ssize_t switch_state_show(struct device *dev,
				 struct device_attribute *attr, char *buf)
{
	struct switch_dev *sdev = dev_get_drvdata(dev);
	ssize_t ret;

	if (!sdev)
		return -ENODEV;

	mutex_lock(&sdev->lock);
	if (sdev->print_state) {
		ret = sdev->print_state(sdev, buf);
		if (ret >= 0)
			goto out;
	}
	ret = sysfs_emit(buf, "%d\n", sdev->state);
out:
	mutex_unlock(&sdev->lock);
	return ret;
}

static ssize_t switch_name_show(struct device *dev,
				struct device_attribute *attr, char *buf)
{
	struct switch_dev *sdev = dev_get_drvdata(dev);
	ssize_t ret;

	if (!sdev)
		return -ENODEV;

	if (sdev->print_name) {
		ret = sdev->print_name(sdev, buf);
		if (ret >= 0)
			return ret;
	}
	return sysfs_emit(buf, "%s\n", sdev->name);
}

static DEVICE_ATTR(state, 0444, switch_state_show, NULL);
static DEVICE_ATTR(name, 0444, switch_name_show, NULL);

int switch_get_state(struct switch_dev *sdev)
{
	int state;

	if (!sdev)
		return -EINVAL;

	mutex_lock(&sdev->lock);
	state = sdev->state;
	mutex_unlock(&sdev->lock);
	return state;
}
EXPORT_SYMBOL_GPL(switch_get_state);

void switch_set_state(struct switch_dev *sdev, int state)
{
	char name_buf[128];
	char state_buf[128];
	char *envp[] = { name_buf, state_buf, NULL };
	char *page;
	ssize_t len;
	int changed;

	if (!sdev)
		return;

	mutex_lock(&sdev->lock);
	if (!sdev->dev)
		goto out;

	changed = sdev->state != state;
	if (!changed)
		goto out;

	sdev->state = state;
	page = (char *)get_zeroed_page(GFP_KERNEL);
	if (!page) {
		kobject_uevent(&sdev->dev->kobj, KOBJ_CHANGE);
		goto out;
	}

	if (sdev->print_name)
		len = sdev->print_name(sdev, page);
	else
		len = sysfs_emit(page, "%s\\n", sdev->name);
	if (len < 0)
		goto plain_uevent;
	if (len && page[len - 1] == '\\n')
		page[len - 1] = '\\0';
	scnprintf(name_buf, sizeof(name_buf), "SWITCH_NAME=%s", page);

	memset(page, 0, PAGE_SIZE);
	if (sdev->print_state)
		len = sdev->print_state(sdev, page);
	else
		len = sysfs_emit(page, "%d\\n", state);
	if (len < 0)
		goto plain_uevent;
	if (len && page[len - 1] == '\\n')
		page[len - 1] = '\\0';
	scnprintf(state_buf, sizeof(state_buf), "SWITCH_STATE=%s", page);

	kobject_uevent_env(&sdev->dev->kobj, KOBJ_CHANGE, envp);
	free_page((unsigned long)page);
	goto out;

plain_uevent:
	free_page((unsigned long)page);
	kobject_uevent(&sdev->dev->kobj, KOBJ_CHANGE);
out:
	mutex_unlock(&sdev->lock);
}
EXPORT_SYMBOL_GPL(switch_set_state);

int switch_dev_register(struct switch_dev *sdev)
{
	int ret;

	if (!sdev || !sdev->name || !*sdev->name)
		return -EINVAL;

	mutex_lock(&switch_class_lock);
	if (IS_ERR_OR_NULL(switch_class)) {
		ret = -ENODEV;
		goto unlock;
	}

	mutex_init(&sdev->lock);
	sdev->index = atomic_inc_return(&switch_device_count);
	sdev->dev = device_create(switch_class, NULL, MKDEV(0, sdev->index),
				  sdev, "%s", sdev->name);
	if (IS_ERR(sdev->dev)) {
		ret = PTR_ERR(sdev->dev);
		sdev->dev = NULL;
		goto unlock;
	}

	ret = device_create_file(sdev->dev, &dev_attr_state);
	if (ret)
		goto err_device;

	ret = device_create_file(sdev->dev, &dev_attr_name);
	if (ret)
		goto err_state;

	sdev->state = 0;
	mutex_unlock(&switch_class_lock);
	return 0;

err_state:
	device_remove_file(sdev->dev, &dev_attr_state);
err_device:
	device_destroy(switch_class, MKDEV(0, sdev->index));
	sdev->dev = NULL;
unlock:
	mutex_unlock(&switch_class_lock);
	return ret;
}
EXPORT_SYMBOL_GPL(switch_dev_register);

void switch_dev_unregister(struct switch_dev *sdev)
{
	struct device *dev;

	if (!sdev || !sdev->dev)
		return;

	/* Stop new sysfs callbacks before invalidating the device pointer. */
	device_remove_file(sdev->dev, &dev_attr_name);
	device_remove_file(sdev->dev, &dev_attr_state);

	mutex_lock(&sdev->lock);
	dev = sdev->dev;
	sdev->dev = NULL;
	if (dev)
		device_destroy(switch_class, MKDEV(0, sdev->index));
	mutex_unlock(&sdev->lock);
}
EXPORT_SYMBOL_GPL(switch_dev_unregister);

static int __init switch_class_init(void)
{
	switch_class = class_create("switch");
	if (IS_ERR(switch_class))
		return PTR_ERR(switch_class);

	return 0;
}

static void __exit switch_class_exit(void)
{
	if (!IS_ERR_OR_NULL(switch_class))
		class_destroy(switch_class);
}

subsys_initcall(switch_class_init);
module_exit(switch_class_exit);

MODULE_DESCRIPTION("Android switch class compatibility driver");
MODULE_LICENSE("GPL");
