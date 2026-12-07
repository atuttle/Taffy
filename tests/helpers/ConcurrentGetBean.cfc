component {

	/**
	 * Calls factory.getBean() for each name on its own thread, all at once, and returns
	 * the beans in the same order. Rethrows the first thread error.
	 */
	public array function getBeans(required any factory, required array beanNames) {
		var threadNames = [];
		var beans = [];
		var i = 0;
		var threadName = "";
		variables.factory = arguments.factory;
		for (i = 1; i <= arrayLen(arguments.beanNames); i++) {
			threadName = "taffyGetBean" & i & "_" & replace(createUUID(), "-", "", "all");
			arrayAppend(threadNames, threadName);
			thread name="#threadName#" action="run" beanName="#arguments.beanNames[i]#" {
				thread.bean = variables.factory.getBean(attributes.beanName);
			}
		}
		thread action="join" name="#arrayToList(threadNames)#" timeout="30000";
		for (threadName in threadNames) {
			if (structKeyExists(cfthread[threadName], "error")) {
				throw(message=cfthread[threadName].error.message, detail=cfthread[threadName].error.detail);
			}
			if (!structKeyExists(cfthread[threadName], "bean")) {
				throw(message="Thread #threadName# did not finish");
			}
			arrayAppend(beans, cfthread[threadName].bean);
		}
		return beans;
	}

}
