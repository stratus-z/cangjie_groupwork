package ohos_app_cangjie_entry.models
import std.collection.ArrayList
public func isPublisher(job: Job, userName: String): Bool {
	return userName.size > 0 && job.publisherName == userName
}
public func findJobById(list: ArrayList<Job>, jobId: Int64): Option<Job> {
	for (job in list) {
		if (job.id == jobId) { return Some(job) }
	}
	return None
}
public func refreshSelectedJob(selectedJob: Option<Job>, list: ArrayList<Job>): Option<Job> {
	match (selectedJob) {
		case Some(selected) =>
			match (findJobById(list, selected.id)) {
				case Some(job) => return Some(job)
				case None => return selectedJob
			}
		case None => return selectedJob
	}
}
public func findApplication(job: Job, userName: String): Option<Application> {
	if (userName.size == 0) { return None }
	for (app in job.applications) {
		if (app.name == userName) { return Some(app) }
	}
	return None
}
public func jobsPublishedByUser(list: ArrayList<Job>, userName: String): ArrayList<Job> {
	let result = ArrayList<Job>()
	for (job in list) {
		if (isPublisher(job, userName)) { result.add(job) }
	}
	return result
}
public func jobsAppliedByUser(list: ArrayList<Job>, userName: String): ArrayList<Job> {
	let result = ArrayList<Job>()
	for (job in list) {
		if (findApplication(job, userName).isSome()) { result.add(job) }
	}
	return result
}
public func jobsMatchingPublishStatus(list: ArrayList<Job>, selectedStatus: String): ArrayList<Job> {
	let result = ArrayList<Job>()
	for (job in list) {
		if (selectedStatus == TaskType.all || statusForJob(job) == selectedStatus) { result.add(job) }
	}
	return result
}
public func jobsMatchingApplicationStatus(list: ArrayList<Job>, selectedStatus: String, userName: String): ArrayList<Job> {
	let result = ArrayList<Job>()
	for (job in list) {
		let status = applicationStatusOf(job, userName)
		if (selectedStatus == TaskType.all || status == selectedStatus) { result.add(job) }
	}
	return result
}
public func countUserJobStats(list: ArrayList<Job>, userName: String): (Int64, Int64) {
	var published: Int64 = 0
	var applied: Int64 = 0
	for (job in list) {
		if (isPublisher(job, userName)) { published++ }
		if (findApplication(job, userName).isSome()) { applied++ }
	}
	return (published, applied)
}
public func applicationStatusOf(job: Job, userName: String): String {
	match (findApplication(job, userName)) {
		case Some(app) => return app.status
		case None => return ""
	}
}
public func canApply(job: Job, userName: String): Bool {
	return userName.size > 0 && !isPublisher(job, userName) && findApplication(job, userName).isNone() &&
		job.recruited < job.totalQuota && job.status != TaskStatus.inProgress
}
public func hasKeyword(job: Job, keyword: String): Bool {
	let value = keyword.trimAscii();
	if (value.size == 0) { return true }
	return job.title.indexOf(value).isSome() || job.desc.indexOf(value).isSome() ||
		job.location.indexOf(value).isSome() || job.publisherName.indexOf(value).isSome()
}
public func matchesTaskType(job: Job, selectedType: String): Bool {
	return selectedType == TaskType.all || job.taskType == selectedType
}
public func countApplications(job: Job, status: String): Int64 {
	var count: Int64 = 0;
	for (app in job.applications) {
		if (app.status == status) { count++ }
	}
	return count
}
public func statusForJob(job: Job): String {
	if (job.recruited >= job.totalQuota) { return TaskStatus.inProgress }
	if (countApplications(job, ApplicationStatus.pending) > 0) { return TaskStatus.reviewing }
	return TaskStatus.recruiting
}
