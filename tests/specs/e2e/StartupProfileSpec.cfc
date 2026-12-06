component extends="testbox.system.BaseSpec" {

	function run() {
		describe("startup profile in the dashboard", function() {

			beforeEach(function() {
				variables.baseUrl = "http://#cgi.server_name#:#cgi.server_port#/tests/fixtures/startupProfile/index.cfm";
				variables.isLucee = structKeyExists(server, "lucee");
			});

			it("shows deferred rows and ranks body-heavy resources when the engine runs them at metadata time", function() {
				var result = {};
				cfhttp(url="#baseUrl#?reload=true", result="result", timeout=30);
				expect(val(result.statusCode)).toBe(200);
				var html = result.fileContent;

				expect(html).toInclude('data-modal-target="startupProfile"');
				expect(html).toInclude('<dialog id="startupProfile"');
				var slow = find('data-component="SlowResource"', html);
				var warmup = find('data-component="WarmupResource"', html);
				var broken = find('data-component="BrokenResource"', html);
				expect(slow).toBeGT(0);
				expect(warmup).toBeGT(0);
				expect(broken).toBeGT(0);

				expect(mid(html, slow, find("</tr>", html, slow) - slow)).toInclude("deferred");
				expect(mid(html, warmup, find("</tr>", html, warmup) - warmup)).toInclude("deferred");

				if (variables.isLucee) {
					expect(warmup).toBeGT(slow);
					expect(mid(html, broken, find("</tr>", html, broken) - broken)).toInclude("skipped");
				} else {
					expect(mid(html, broken, find("</tr>", html, broken) - broken)).toInclude("deferred");
				}
			});

			it("leaves the dashboard and resources as before when off", function() {
				var result = {};
				cfhttp(url="#baseUrl#?profileStartup=false&reload=true", result="result", timeout=30);
				expect(val(result.statusCode)).toBe(200);
				expect(result.fileContent).notToInclude('data-modal-target="startupProfile"');
				expect(result.fileContent).notToInclude('<dialog id="startupProfile"');
				expect(result.fileContent).toInclude('>/slow</code>');
				expect(result.fileContent).toInclude('>/warmup</code>');

				cfhttp(url="#baseUrl#/warmup?profileStartup=false", result="result", timeout=30);
				expect(val(result.statusCode)).toBe(200);
				expect(deserializeJson(result.fileContent).resource).toBe("warmup");
			});

		});
	}

}
