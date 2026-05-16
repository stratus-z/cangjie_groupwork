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
public func appliedAtOf(job: Job, userName: String): String {
	match (findApplication(job, userName)) {
		case Some(app) => return app.appliedAt
		case None => return "刚刚"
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
public func filterMarketJobs(list: ArrayList<Job>, keyword: String, selectedType: String): ArrayList<Job> {
	let result = ArrayList<Job>()
	for (job in list) {
		if (hasKeyword(job, keyword) && matchesTaskType(job, selectedType)) { result.add(job) }
	}
	return result
}
public func buildJobsOverviewSnapshot(list: ArrayList<Job>, userName: String): (String, String, Int64) {
	var snapshot = ""
	var mySnapshot = ""
	var pendingCount: Int64 = 0
	for (job in list) {
		snapshot += job.id.toString() + ":" + job.recruited.toString() + "/" + job.totalQuota.toString() + ":"
		if (isPublisher(job, userName)) { pendingCount += countApplications(job, ApplicationStatus.pending) }
		for (app in job.applications) {
			snapshot += app.name + "-" + app.status + ";"
			if (app.name == userName) {
				mySnapshot += job.id.toString() + ":" + app.status + ":" + job.recruited.toString() + "/"
					+ job.totalQuota.toString() + "|"
			}
		}
		snapshot += "|"
	}
	return (snapshot, mySnapshot, pendingCount)
}
public class ReviewSnapshot {
	public let keys: ArrayList<String>
	public let names: ArrayList<String>
	public let contacts: ArrayList<String>
	public let statuses: ArrayList<String>
	public let messages: ArrayList<String>
	public let appliedTimes: ArrayList<String>
	public let pendingCount: Int64
	public let approvedCount: Int64
	public init(keys: ArrayList<String>, names: ArrayList<String>, contacts: ArrayList<String>,
		statuses: ArrayList<String>, messages: ArrayList<String>, appliedTimes: ArrayList<String>,
		pendingCount: Int64, approvedCount: Int64) {
		this.keys = keys; this.names = names; this.contacts = contacts; this.statuses = statuses
		this.messages = messages; this.appliedTimes = appliedTimes
		this.pendingCount = pendingCount; this.approvedCount = approvedCount
	}
}
public func reviewKeyOf(index: Int64, name: String, status: String, tick: Int64): String {
	return index.toString() + ":" + name + ":" + status + ":" + tick.toString()
}
public func buildReviewSnapshot(job: Job, tick: Int64): ReviewSnapshot {
	let keys = ArrayList<String>()
	let names = ArrayList<String>()
	let contacts = ArrayList<String>()
	let statuses = ArrayList<String>()
	let messages = ArrayList<String>()
	let appliedTimes = ArrayList<String>()
	var pendingCount: Int64 = 0
	var approvedCount: Int64 = 0
	var index: Int64 = 0
	for (app in job.applications) {
		keys.add(reviewKeyOf(index, app.name, app.status, tick))
		names.add(app.name); contacts.add(app.contactInfo); statuses.add(app.status)
		messages.add(app.applyMessage); appliedTimes.add(app.appliedAt)
		if (app.status == ApplicationStatus.pending) { pendingCount++ }
		if (app.status == ApplicationStatus.approved) { approvedCount++ }
		index++
	}
	return ReviewSnapshot(keys, names, contacts, statuses, messages, appliedTimes, pendingCount, approvedCount)
}
public func updateReviewSnapshot(prev: ReviewSnapshot, appName: String, nextStatus: String, tick: Int64): ReviewSnapshot {
	let keys = ArrayList<String>()
	let names = ArrayList<String>()
	let contacts = ArrayList<String>()
	let statuses = ArrayList<String>()
	let messages = ArrayList<String>()
	let appliedTimes = ArrayList<String>()
	var pendingCount: Int64 = 0
	var approvedCount: Int64 = 0
	var index: Int64 = 0
	while (index < prev.names.size) {
		let name = prev.names[index]
		let status = if (name == appName) { nextStatus } else { prev.statuses[index] }
		keys.add(reviewKeyOf(index, name, status, tick))
		names.add(name); contacts.add(prev.contacts[index]); statuses.add(status)
		messages.add(prev.messages[index]); appliedTimes.add(prev.appliedTimes[index])
		if (status == ApplicationStatus.pending) { pendingCount++ }
		if (status == ApplicationStatus.approved) { approvedCount++ }
		index++
	}
	return ReviewSnapshot(keys, names, contacts, statuses, messages, appliedTimes, pendingCount, approvedCount)
}
public func adjustRecruitedAfterDecision(job: Job, prevStatus: String, nextStatus: String): Unit {
	if (prevStatus != ApplicationStatus.approved && nextStatus == ApplicationStatus.approved) {
		job.recruited++
	}
	if (prevStatus == ApplicationStatus.approved && nextStatus != ApplicationStatus.approved && job.recruited > 0) {
		job.recruited--
	}
}
public func applyDecisionToJob(job: Job, appName: String, nextStatus: String): Unit {
	for (app in job.applications) {
		if (app.name == appName) {
			adjustRecruitedAfterDecision(job, app.status, nextStatus)
			app.status = nextStatus
			return
		}
	}
}
public func emptyReviewSnapshot(): ReviewSnapshot {
	return ReviewSnapshot(ArrayList<String>(), ArrayList<String>(), ArrayList<String>(),
		ArrayList<String>(), ArrayList<String>(), ArrayList<String>(), 0, 0)
}
