Macro "Network Criticality" (vtm_map, nMC, sub_outpath, net_name, mcExp, SYSTIME, conv)

	RunMacro("TCB Init")
	
	//Open the map and get necessary layer info
	om11 = OpenMap(vtm_map, { })
	link_layer_info = GetLayerInfo("VT Region Links")
	dbd_name = link_layer_info[11]
	taz_layer_info = GetLayerInfo("Vermont TAZs")
	
	//Set a query of links to include in the disruption simulations by selecting those that are inside the subarea TAZs
	SetLayer(taz_layer_info[11])
	taz_set = SelectByQuery("TAZs for Subarea", "Several", "Select * where Subarea = 1", )
	rh = GetFirstRecord("Vermont TAZs|TAZs for Subarea", {{"ID", "Ascending"}})

	for s = 1 to taz_set do
		curr_taz_coords = GetArea(RH2ID(rh))
		taz_set_coords = taz_set_coords + curr_taz_coords[3]
		rh = GetNextRecord("Vermont TAZs|TAZs for Subarea", null, {{"ID", "Ascending"}})
		end
        
	SetLayer(dbd_name)
	qLinks = SelectByShape("LinkSet", "Several", taz_set_coords)

	//Read in the VSs by ID
	Sort_Links.[Sort Order] = {{"ID", "Ascending"}}
	vLFP = GetDataVectors(dbd_name + "|LinkSet", {"ID", "VS"}, Sort_Links)

	//Calculate the LFP
	vProbFail = vLFP[2]*0.03674
	aProbFail = VectorToArray(vProbFail)

	//Calculate the RDS
	vDamage = vLFP[2]/10.5
	
	//Assume the LFPs are link failure probabilities (0 to 1) for each link, for each of nMC simulations
	nFailures = R2I(Round(nMC*vProbFail,0))
	nSuccesses = nMC - nFailures
	
	//rand_bag is an array of 2 vectors, each with nMC elements
	dim rand_bag[2]
	rand_bag[1] = Vector(nMC, "Float", )
	rand_bag[2] = Vector(nMC, "Long", )
	
	//vFail is a vector of nMC 0s and 1s
	vFail = Vector(nMC, "Long", )

	//r is a vector of random numbers with nMC elements
	r = Vector(nMC, "Float", )
	
	//aDisrupt is an array of n (number of links) vectors, each with nMC elements which consist of the link failure states for each of the simulations for each link
	dim aDisrupt[vLFP[1].length]
	for n = 1 to aProbFail.length do
		aDisrupt[n] = Vector(nMC, "Float", )
		end
		
	//vFail indicates whether or not the link failed, aProbFail[n] is the disruption %
	for n = 1 to aProbFail.length do
	
		for i = 0 to nFailures[n] do
			vFail[i+1] = 1
			r[i+1] = RandomNumber()
			end
			
		start = nFailures[n] + 1
		end = start - 1 + nSuccesses[n]
			
		for j = start to end do
			vFail[j] = 0
			r[j] = RandomNumber()
			end
		
		//Rand_bag is randomly-ordered array of vectors with nMC occurences of 0s and 1s, such that there are nFailures[n] 1s - the sorting by r randomizes the occurrence of failures
		
		rand_bag = SortVectors({r, vFail},)
		
		//aDisrupt is an array of nMC states for link n, either 0 if it didn't fail or the RDS (vDamage) if it did
		for k = 1 to nMC do
			
			aDisrupt[n][k] = vDamage[n]*rand_bag[2][k]
			end
	
		end

	// a_Disrupt is a restructured version of aDisrupt that will be used in Network Criticality Procedure
	dim a_Disrupt[nMC]
	
	for m = 1 to nMC do
		//field_array[m] = {"Sim_" + I2S(m), "Real", 12, 2, }
		a_Disrupt[m] = Vector(vLFP[1].length, "Float", )
		for n = 1 to vLFP[1].length do
			a_Disrupt[m][n] = aDisrupt[n][m]
			end
		end

	//****Run the Network Criticality Procedure****
	
	//c will be an individual increase in VHT
	c = Vector(nMC, "Float", )
	//c_a will be a vector of the sum of c's for each link
	c_a = Vector(vLFP[2].length, "Float", {{"Constant", 0}})
	
	systime_full = SYSTIME

	//This loop runs for each Monte Carlo simulation, nMC
	for p = 1 to nMC do

		//Set the query statement and execute query
		SetLayer("VT Region Links")
		link_layer_info = GetLayerInfo("VT Region Links")
	
		//Calculate the updated capacities
		aCaps = GetDataVectors(dbd_name + "|LinkSet", {"ID", "AB_Daily_Cap", "BA_Daily_Cap"}, Sort_Links)
		//aCaps[2] is a vector of "AB_Daily_Cap"
		//aCaps[3] is a vector of "BA_Daily_Cap"
		ABNewCap = aCaps[2]*(1-a_Disrupt[p])
		BANewCap = aCaps[3]*(1-a_Disrupt[p])
		SetDataVector(dbd_name + "|LinkSet", "AB_Daily_Cap", ABNewCap, {{"Sort Order",{{"ID","Ascending"}}}})
		SetDataVector(dbd_name + "|LinkSet", "BA_Daily_Cap", BANewCap, {{"Sort Order",{{"ID","Ascending"}}}})
		
		//Update the network
		Opts2 = null
		Opts2.Input.Database = link_layer_info[10]
		Opts2.Input.Network = net_name
		Opts2.Input.[Link Set] = {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11]}
		Opts2.Global.[Fields Indices] = "Daily_Cap"
		Opts2.Global.Options.[Link Fields] = {{link_layer_info[11] + "." + "AB_Daily_Cap", link_layer_info[11] + "." + "BA_Daily_Cap"}}
		Opts2.Global.Options.Constants = {1}
		ret_value_un1 = RunMacro("TCB Run Operation", 1, "Update Network Field", Opts2)
		
		//Calculate updated travel times
		aTimes = GetDataVectors(dbd_name + "|LinkSet", {"ID", "AB_FF_Time", "BA_FF_Time"}, Sort_Links)
		ABNewTT = aTimes[2]*(1+a_Disrupt[p])
		BANewTT = aTimes[3]*(1+a_Disrupt[p])
		SetDataVector(dbd_name + "|LinkSet", "AB_FF_Time", ABNewTT, {{"Sort Order",{{"ID","Ascending"}}}})
		SetDataVector(dbd_name + "|LinkSet", "BA_FF_Time", BANewTT, {{"Sort Order",{{"ID","Ascending"}}}})
		
		//Update the network
		Opts2.Global.[Fields Indices] = "FF_Time"
		Opts2.Global.Options.[Link Fields] = {{link_layer_info[11] + "." + "AB_FF_Time", link_layer_info[11] + "." + "BA_FF_Time"}}
		Opts2.Global.Options.Constants = {1}
		ret_value_un2 = RunMacro("TCB Run Operation", 1, "Update Network Field", Opts2)
		
		//Run the MMA assignment with the disrupted network
	
		link_path = SplitPath(link_layer_info[10])

		Opts = null
		Opts.Input.Database = link_layer_info[10]
		Opts.Input.Network = net_name
		Opts.Input.[OD Matrix Currency] = mcExp
		Opts.Input.[Exclusion Link Sets] = {{link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Trucks", "Select * where NoTrucks = 1"}, {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Traffic", "Select * where NoTraffic = 1"}}
		Opts.Field.[Turn Attributes] = {"PENALTY", "PENALTY"}
		Opts.Field.[Class Names] = {"TRUCK_VTs", "PassCar_VTs"}
		Opts.Field.[Operating Cost Fields] = {"None", "None"}
		Opts.Field.[Fixed Toll Fields] = {"n/a", "n/a"}
		Opts.Field.[PCE Fields] = {"None", "None"}
		Opts.Field.[VDF Fld Names] = {"FF_Time", "Daily_Cap", "Alpha", "Beta", "None"}
		Opts.Global.[Load Method] = "UE"
		Opts.Global.[Loading Multiplier] = 1
		Opts.Global.[N Conjugate] = 2
		Opts.Global.Convergence = conv
		Opts.Global.Iterations = 500
		Opts.Global.[Stoch Error] = 5
		Opts.Global.[Stochastic Function] = "Normal"
		Opts.Global.[Number of Classes] = 2
		Opts.Global.[Class PCEs] = {1, 1}
		Opts.Global.[Class VOIs] = {1, 1}
		Opts.Global.[VDF DLL] = link_path[1] + link_path[2] + "\\bpr.vdf"
		Opts.Global.[VDF Defaults] = {, , 0.15, 4, 0}
		Opts.Output.[Flow Table] = sub_outpath + "\\MMA_LinkFlowFY" + I2S(p) + ".bin"
		Opts.Output.[Iteration Log] = sub_outpath + "\\MMA_IterationLogFY" + I2S(p) + ".bin"

		ret_value_mma_fy = RunMacro("TCB Run Procedure", "MMA", Opts, &Ret)
		
		SYSTIME = Ret[2].[Total VHT]

		//Calculate network cost (c) for this simulation
		c[p] = SYSTIME - systime_full
		
		//Determine if this simulation involves link q being disrupted and, if it does, add the c for this simulation to network cost for link a, c_a
		for q = 1 to vLFP[2].length do
			if aDisrupt[q][p] > 0 then do
				c_a[q] = c_a[q] + c[p]
				end
			end
		
		//Restore the reduced capacity and travel time to full
		SetDataVector(dbd_name + "|LinkSet", "AB_Daily_Cap", aCaps[2], {{"Sort Order",{{"ID","Ascending"}}}})
		SetDataVector(dbd_name + "|LinkSet", "BA_Daily_Cap", aCaps[3], {{"Sort Order",{{"ID","Ascending"}}}})
		SetDataVector(dbd_name + "|LinkSet", "AB_FF_Time", aTimes[2], {{"Sort Order",{{"ID","Ascending"}}}})
		SetDataVector(dbd_name + "|LinkSet", "BA_FF_Time", aTimes[3], {{"Sort Order",{{"ID","Ascending"}}}})

		Opts2 = null
		Opts2.Input.Database = link_layer_info[10]
		Opts2.Input.Network = net_name
		Opts2.Input.[Link Set] = {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11]}
		Opts2.Global.[Fields Indices] = "Daily_Cap"
		Opts2.Global.Options.[Link Fields] = {{link_layer_info[11] + "." + "AB_Daily_Cap", link_layer_info[11] + "." + "BA_Daily_Cap"}}
		Opts2.Global.Options.Constants = {1}
		ret_value_un3 = RunMacro("TCB Run Operation", 1, "Update Network Field", Opts2)
		
		Opts2.Global.[Fields Indices] = "FF_Time"
		Opts2.Global.Options.[Link Fields] = {{link_layer_info[11] + "." + "AB_FF_Time", link_layer_info[11] + "." + "BA_FF_Time"}}
		Opts2.Global.Options.Constants = {1}
		ret_value_un4 = RunMacro("TCB Run Operation", 1, "Update Network Field", Opts2)

		//Clean up by getting rid of the assignment output files? Or did they overwrite one another?
		DeleteFile(sub_outpath + "\\MMA_LinkFlowFY" + I2S(p) + ".bin")
		DeleteFile(sub_outpath + "\\MMA_LinkFlowFY" + I2S(p) + ".dcb")
		DeleteFile(sub_outpath + "\\MMA_IterationLogFY" + I2S(p) + ".bin")
		DeleteFile(sub_outpath + "\\MMA_IterationLogFY" + I2S(p) + ".dcb")

		//This completes the simulation loop
		end
	
	//Calculate C (one value) - the average increase in VHT across all simulations
	cSum = VectorStatistic(c, "Sum", )
	C = cSum/nMC

	//Calculate C_a (one value for each link) - the average increase in VHT for ONLY those simulations when link a was disrupted
	//Calculate NCI_a, which is the difference between C and C_a for link a
	C_a = Vector(vLFP[2].length, "Float", )
	NCI_a = Vector(vLFP[2].length, "Float", )
	
	//Calculate the NCI of each link
	for s = 1 to vLFP[2].length do
		if nFailures[s] > 0 then do
			C_a[s] = c_a[s]/nFailures[s]
			NCI_a[s] = C_a[s] - C
			end
		//Links that didn't fail will have an NCI of 0
		else do
			NCI_a[s] = 0
			end
		end
	
	//Write NCI's to an output table
	lri_output = CreateTable("lri_output", sub_outpath + "\\FYLRI_Output.bin", "FFB", {{"Link ID", "Integer", 10, ,"Yes"},{"LFP", "Real", 10, 3, "No"},{"RDS", "Real", 10, 3, "No"},{"NCI", "Float", 10, 1, "No"}})
	rh = AddRecords("lri_output", , , {{"Empty Records", vLFP[1].length}})
	SetDataVectors("lri_output|", {{"Link ID", vLFP[1]}, {"LFP", vProbFail},{"RDS", vDamage},{"NCI", NCI_a}}, )
	
	//Added by Caliper
	ResetLogFile()
	ResetReportFile()

	//Close everything and void Options
	maps = GetMapNames()
	for i = 1 to maps.length do
		CloseMap(maps[i])
		end

	vws = GetViewNames()
	for i = 1 to vws.length do
		CloseView(vws[i])
		end
		
	Opts = null
	
endMacro