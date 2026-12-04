Macro "Network Criticality" (vtm_map, nMC, sub_outpath, net_name, mcExp, SYSTIME, conv)

	RunMacro("TCB Init")

	//****Diagnostic settings****
	//stop_on_bad_inputs = 1: stop before the simulations if any subarea link has a null, negative, or out-of-range VS (LFP) or Damage (RDS).
	//   These values either crash the disruption schedule (VS > 1) or produce zero/negative capacities (Damage >= 1) that make the assignment fail.
	//diag_mode = 1: do NOT reset the TransCAD log and report files after each simulation, so the error message for a failed assignment is kept.
	//   Use this for short diagnostic runs (e.g., 25-100 simulations); for long production runs set it to 0 so the log files do not grow without bound.
	//save_schedule = 1: write the disruption schedule (which links were damaged in which simulation) to NC_DisruptionSchedule.csv.
	stop_on_bad_inputs = 1
	diag_mode = 1
	save_schedule = 1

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

	//****Protect the original capacities and free-flow times****
	//The damaged values for each simulation are written ONLY to these scratch fields, and the network is updated from them.
	//AB/BA_Daily_Cap and AB/BA_FF_Time in the line layer are never modified, so a crash, cancel, or failed assignment
	//cannot leave reduced capacities or increased travel times behind for later runs.
	//The scratch fields are added before the link selection set is created so the table change cannot disturb it.
	nc_flds = {"NC_AB_Cap", "NC_BA_Cap", "NC_AB_FFT", "NC_BA_FFT"}
	RunMacro("NC Add Real Fields", dbd_name, nc_flds)
	//Initialize the scratch fields for ALL links to the original values (overwrites anything left by an earlier crashed run)
	vAll = GetDataVectors(dbd_name + "|", {"ID", "AB_Daily_Cap", "BA_Daily_Cap", "AB_FF_Time", "BA_FF_Time"}, {{"Sort Order", {{"ID", "Ascending"}}}})
	SetDataVectors(dbd_name + "|", {{"NC_AB_Cap", vAll[2]}, {"NC_BA_Cap", vAll[3]}, {"NC_AB_FFT", vAll[4]}, {"NC_BA_FFT", vAll[5]}}, {{"Sort Order", {{"ID", "Ascending"}}}})
	vAll = null

	qLinks = SelectByShape("LinkSet", "Several", taz_set_coords)

	//Read in the VSs by ID
	Sort_Links.[Sort Order] = {{"ID", "Ascending"}}
	vLFP = GetDataVectors(dbd_name + "|LinkSet", {"ID", "VS", "Damage"}, Sort_Links)

	//Original (intact) subarea capacities and free-flow times, read ONCE and held in memory for the whole run
	//vOrig[1] = AB_Daily_Cap, vOrig[2] = BA_Daily_Cap, vOrig[3] = AB_FF_Time, vOrig[4] = BA_FF_Time
	vOrig = GetDataVectors(dbd_name + "|LinkSet", {"AB_Daily_Cap", "BA_Daily_Cap", "AB_FF_Time", "BA_FF_Time"}, Sort_Links)

	//Calculate the LFP
	vProbFail = vLFP[2]
	aProbFail = VectorToArray(vProbFail)

	//Calculate the RDS
	vDamage = vLFP[3]

	//****Input check: validate VS (LFP) and Damage (RDS) and estimate how congested each link would be if damaged****
	//Writes NC_InputCheck.txt (summary) and NC_InputCheck_Links.csv (one row per subarea link) to the subarea output folder
	nLinks = vLFP[1].length
	vChk = GetDataVectors(dbd_name + "|LinkSet", {"ID", "AB_Daily_Cap", "BA_Daily_Cap", "Alpha", "Beta"}, Sort_Links)

	//Baseline (intact network) flows from the subarea assignment, matched to the subarea links by ID
	vFlowAB = Vector(nLinks, "Float", )
	vFlowBA = Vector(nLinks, "Float", )
	have_flows = 0
	flow_file = sub_outpath + "\\Subarea_LinkFlow.bin"
	if GetFileInfo(flow_file) <> null then do
		flow_vw = OpenTable("NC_BaseFlow", "FFB", {flow_file, })
		flow_flds = GetFields(flow_vw, "All")
		if ArrayPosition(flow_flds[1], {"AB_Flow"}, ) > 0 and ArrayPosition(flow_flds[1], {"BA_Flow"}, ) > 0 then do
			vF = GetDataVectors(flow_vw + "|", {"ID1", "AB_Flow", "BA_Flow"}, {{"Sort Order", {{"ID1", "Ascending"}}}})
			nF = vF[1].length
			//Both lists are sorted by ascending link ID, so match them in a single pass
			j = 1
			for n = 1 to nLinks do
				done = 0
				while done = 0 do
					if j > nF then do
						done = 1
						end
					else do
						if vF[1][j] < vLFP[1][n] then j = j + 1 else done = 1
						end
					end
				if j <= nF then do
					if vF[1][j] = vLFP[1][n] then do
						vFlowAB[n] = vF[2][j]
						vFlowBA[n] = vF[3][j]
						end
					end
				end
			have_flows = 1
			end
		CloseView(flow_vw)
		end

	//vMult is the worst-direction BPR delay multiplier (t/t0) each link would have if damaged and still carrying its baseline flow.
	//Very large values identify links where damage leaves almost no capacity for traffic that cannot easily divert.
	vMult = Vector(nLinks, "Float", )

	n_vs_null = 0
	n_vs_neg = 0
	n_vs_gt1 = 0
	n_dm_null = 0
	n_dm_neg = 0
	n_dm_ge1 = 0
	n_dm_gt099 = 0
	n_cap_null = 0
	n_mismatch = 0
	n_mult_1e3 = 0
	n_mult_1e6 = 0
	n_vulnerable = 0

	chk_csv = OpenFile(sub_outpath + "\\NC_InputCheck_Links.csv", "w")
	WriteLine(chk_csv, "LinkID,VS_LFP,Damage_RDS,AB_Daily_Cap,BA_Daily_Cap,Alpha,Beta,AB_BaseFlow,BA_BaseFlow,AB_DamagedCap,BA_DamagedCap,AB_DelayMult,BA_DelayMult,Flags")

	for n = 1 to nLinks do
		vs = vLFP[2][n]
		dm = vLFP[3][n]
		capAB = vChk[2][n]
		capBA = vChk[3][n]
		alpha = vChk[4][n]
		beta = vChk[5][n]
		//Use the same defaults as the MMA VDF Defaults when Alpha or Beta are missing
		if alpha = null then alpha = 0.15
		if beta = null then beta = 4
		flags = ""

		if vs = null then do
			flags = flags + "VS_NULL "
			n_vs_null = n_vs_null + 1
			end
		else do
			if vs < 0 then do
				flags = flags + "VS_NEGATIVE "
				n_vs_neg = n_vs_neg + 1
				end
			if vs > 1 then do
				flags = flags + "VS_GT_1 "
				n_vs_gt1 = n_vs_gt1 + 1
				end
			if vs > 0 then n_vulnerable = n_vulnerable + 1
			end

		if dm = null then do
			flags = flags + "DAMAGE_NULL "
			n_dm_null = n_dm_null + 1
			end
		else do
			if dm < 0 then do
				flags = flags + "DAMAGE_NEGATIVE "
				n_dm_neg = n_dm_neg + 1
				end
			if dm >= 1 then do
				flags = flags + "DAMAGE_GE_1 "
				n_dm_ge1 = n_dm_ge1 + 1
				end
			if dm > 0.99 and dm < 1 then do
				flags = flags + "DAMAGE_GT_0.99 "
				n_dm_gt099 = n_dm_gt099 + 1
				end
			end

		if vs <> null and dm <> null then do
			if (vs > 0 and dm <= 0) or (vs <= 0 and dm > 0) then do
				flags = flags + "VS_DAMAGE_MISMATCH "
				n_mismatch = n_mismatch + 1
				end
			end

		if capAB = null and capBA = null then do
			flags = flags + "CAPACITY_NULL "
			n_cap_null = n_cap_null + 1
			end

		//Damaged capacities and delay multipliers (only for links that can be damaged)
		dcapAB = null
		dcapBA = null
		multAB = null
		multBA = null
		if vs <> null and dm <> null then do
			if vs > 0 then do
				if capAB <> null then dcapAB = capAB*(1 - dm)
				if capBA <> null then dcapBA = capBA*(1 - dm)
				if have_flows = 1 then do
					multAB = RunMacro("NC BPR Mult", vFlowAB[n], dcapAB, alpha, beta)
					multBA = RunMacro("NC BPR Mult", vFlowBA[n], dcapBA, alpha, beta)
					end
				end
			end

		mx = null
		if multAB <> null then mx = multAB
		if multBA <> null then do
			if mx = null then mx = multBA
			else if multBA > mx then mx = multBA
			end
		vMult[n] = mx
		if mx <> null then do
			if mx > 1000000 then do
				flags = flags + "DELAY_MULT_GT_1E6 "
				n_mult_1e6 = n_mult_1e6 + 1
				end
			else if mx > 1000 then do
				flags = flags + "DELAY_MULT_GT_1E3 "
				n_mult_1e3 = n_mult_1e3 + 1
				end
			end

		row = String(vLFP[1][n]) + "," + RunMacro("NC Fmt", vs) + "," + RunMacro("NC Fmt", dm)
		row = row + "," + RunMacro("NC Fmt", capAB) + "," + RunMacro("NC Fmt", capBA)
		row = row + "," + RunMacro("NC Fmt", alpha) + "," + RunMacro("NC Fmt", beta)
		row = row + "," + RunMacro("NC Fmt", vFlowAB[n]) + "," + RunMacro("NC Fmt", vFlowBA[n])
		row = row + "," + RunMacro("NC Fmt", dcapAB) + "," + RunMacro("NC Fmt", dcapBA)
		row = row + "," + RunMacro("NC Fmt", multAB) + "," + RunMacro("NC Fmt", multBA)
		row = row + "," + Trim(flags)
		WriteLine(chk_csv, row)
		end
	CloseFile(chk_csv)

	n_fatal = n_vs_null + n_vs_neg + n_vs_gt1 + n_dm_null + n_dm_neg + n_dm_ge1

	chk_file = OpenFile(sub_outpath + "\\NC_InputCheck.txt", "w")
	WriteLine(chk_file, "Network Criticality input check: " + GetDateAndTime())
	WriteLine(chk_file, "Subarea links: " + I2S(nLinks) + "   Links with VS > 0: " + I2S(n_vulnerable))
	WriteLine(chk_file, "VS (LFP) min / max: " + RunMacro("NC Fmt", VectorStatistic(vProbFail, "Min", )) + " / " + RunMacro("NC Fmt", VectorStatistic(vProbFail, "Max", )))
	WriteLine(chk_file, "Damage (RDS) min / max: " + RunMacro("NC Fmt", VectorStatistic(vDamage, "Min", )) + " / " + RunMacro("NC Fmt", VectorStatistic(vDamage, "Max", )))
	WriteLine(chk_file, "")
	WriteLine(chk_file, "ERRORS (these will crash the run or make assignments fail):")
	WriteLine(chk_file, "  VS null: " + I2S(n_vs_null))
	WriteLine(chk_file, "  VS < 0: " + I2S(n_vs_neg))
	WriteLine(chk_file, "  VS > 1: " + I2S(n_vs_gt1))
	WriteLine(chk_file, "  Damage null: " + I2S(n_dm_null))
	WriteLine(chk_file, "  Damage < 0: " + I2S(n_dm_neg))
	WriteLine(chk_file, "  Damage >= 1 (damaged capacity <= 0): " + I2S(n_dm_ge1))
	WriteLine(chk_file, "")
	WriteLine(chk_file, "WARNINGS (may cause extreme delays or non-convergence):")
	WriteLine(chk_file, "  Damage > 0.99 and < 1: " + I2S(n_dm_gt099))
	WriteLine(chk_file, "  VS > 0 with Damage = 0, or VS = 0 with Damage > 0: " + I2S(n_mismatch))
	WriteLine(chk_file, "  Both directional capacities null: " + I2S(n_cap_null))
	if have_flows = 1 then do
		WriteLine(chk_file, "  Damaged links with delay multiplier (t/t0) at baseline flow > 1,000: " + I2S(n_mult_1e3))
		WriteLine(chk_file, "  Damaged links with delay multiplier (t/t0) at baseline flow > 1,000,000: " + I2S(n_mult_1e6))
		end
	else do
		WriteLine(chk_file, "  Baseline flows (Subarea_LinkFlow.bin with AB_Flow/BA_Flow) not found; delay multipliers not calculated")
		end
	WriteLine(chk_file, "")
	WriteLine(chk_file, "See NC_InputCheck_Links.csv for per-link values and flags.")
	if n_fatal > 0 and stop_on_bad_inputs = 1 then WriteLine(chk_file, "RUN STOPPED: " + I2S(n_fatal) + " input errors found. Fix the inputs or set stop_on_bad_inputs = 0 in Criticality3.rsc.")
	CloseFile(chk_file)

	if n_fatal > 0 and stop_on_bad_inputs = 1 then do
		ShowMessage("Network Criticality stopped: " + I2S(n_fatal) + " subarea links have invalid VS or Damage values. See " + sub_outpath + "\\NC_InputCheck.txt")
		Return()
		end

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

	//****Set up run logging and valid-simulation tracking****

	//Per-link count of simulations in which the link was disrupted AND the assignment succeeded
	nValidFail = Vector(vLFP[2].length, "Long", {{"Constant", 0}})

	//Count of successful simulations overall
	nValidSims = 0

	//Create the run log file. It is reopened in append mode and closed every iteration so its contents survive a crash.
	log_name = sub_outpath + "\\NC_RunLog.txt"
	log_file = OpenFile(log_name, "w")
	WriteLine(log_file, "Network Criticality run started: " + GetDateAndTime())
	WriteLine(log_file, "Links in disruption set: " + I2S(vLFP[1].length) + "   Monte Carlo simulations: " + I2S(nMC))
	WriteLine(log_file, "Baseline Total VHT: " + Format(systime_full, "*0.00"))
	WriteLine(log_file, "Iteration, DateTime, MMA_ReturnValue, TotalVHT, DeltaVHT, Status")
	CloseFile(log_file)

	//Per-simulation diagnostics: what was damaged in each simulation, so failed simulations can be compared with successful ones
	diag_name = sub_outpath + "\\NC_SimDiagnostics.csv"
	diag_file = OpenFile(diag_name, "w")
	WriteLine(diag_file, "Sim,MMA_Return,UpdateCap_Return,UpdateTime_Return,Status,TotalVHT,DeltaVHT,N_Damaged,Max_Damage,Min_Damaged_Cap,Max_DelayMult,LinkIDs_Damage_GT_0.95,LinkIDs_DelayMult_GT_1E6")
	CloseFile(diag_file)

	if save_schedule = 1 then do
		sched_name = sub_outpath + "\\NC_DisruptionSchedule.csv"
		sched_file = OpenFile(sched_name, "w")
		WriteLine(sched_file, "Sim,LinkID,Damage")
		CloseFile(sched_file)
		end

	//This loop runs for each Monte Carlo simulation, nMC
	for p = 1 to nMC do

		//Set the query statement and execute query
		SetLayer("VT Region Links")
		link_layer_info = GetLayerInfo("VT Region Links")
	
		//Calculate the updated capacities from the in-memory ORIGINAL values and write them to the scratch fields only
		//(every subarea link is rewritten each simulation, so nothing carries over from the previous simulation)
		ABNewCap = vOrig[1]*(1-a_Disrupt[p])
		BANewCap = vOrig[2]*(1-a_Disrupt[p])
		SetDataVector(dbd_name + "|LinkSet", "NC_AB_Cap", ABNewCap, {{"Sort Order",{{"ID","Ascending"}}}})
		SetDataVector(dbd_name + "|LinkSet", "NC_BA_Cap", BANewCap, {{"Sort Order",{{"ID","Ascending"}}}})

		//Diagnostics: summarize the damaged links in this simulation and (optionally) write the schedule
		d_n = 0
		d_maxdm = 0
		d_mincap = null
		d_maxmult = null
		d_ids_dm = ""
		d_ids_mult = ""
		if save_schedule = 1 then sched_file = OpenFile(sched_name, "a")
		for n = 1 to nLinks do
			dd = a_Disrupt[p][n]
			if dd > 0 then do
				d_n = d_n + 1
				if dd > d_maxdm then d_maxdm = dd
				if ABNewCap[n] <> null then do
					if ABNewCap[n] > 0 then do
						if d_mincap = null then d_mincap = ABNewCap[n]
						else if ABNewCap[n] < d_mincap then d_mincap = ABNewCap[n]
						end
					end
				if BANewCap[n] <> null then do
					if BANewCap[n] > 0 then do
						if d_mincap = null then d_mincap = BANewCap[n]
						else if BANewCap[n] < d_mincap then d_mincap = BANewCap[n]
						end
					end
				if vMult[n] <> null then do
					if d_maxmult = null then d_maxmult = vMult[n]
					else if vMult[n] > d_maxmult then d_maxmult = vMult[n]
					if vMult[n] > 1000000 then d_ids_mult = d_ids_mult + String(vLFP[1][n]) + " "
					end
				if dd > 0.95 then d_ids_dm = d_ids_dm + String(vLFP[1][n]) + " "
				if save_schedule = 1 then WriteLine(sched_file, I2S(p) + "," + String(vLFP[1][n]) + "," + Format(dd, "*0.0000"))
				end
			end
		if save_schedule = 1 then CloseFile(sched_file)

		//Update the network
		Opts2 = null
		Opts2.Input.Database = link_layer_info[10]
		Opts2.Input.Network = net_name
		Opts2.Input.[Link Set] = {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11]}
		Opts2.Global.[Fields Indices] = "Daily_Cap"
		Opts2.Global.Options.[Link Fields] = {{link_layer_info[11] + "." + "NC_AB_Cap", link_layer_info[11] + "." + "NC_BA_Cap"}}
		Opts2.Global.Options.Constants = {1}
		ret_value_un1 = RunMacro("TCB Run Operation", 1, "Update Network Field", Opts2)

		//Calculate updated travel times from the in-memory ORIGINAL values and write them to the scratch fields only
		ABNewTT = vOrig[3]*(1+a_Disrupt[p])
		BANewTT = vOrig[4]*(1+a_Disrupt[p])
		SetDataVector(dbd_name + "|LinkSet", "NC_AB_FFT", ABNewTT, {{"Sort Order",{{"ID","Ascending"}}}})
		SetDataVector(dbd_name + "|LinkSet", "NC_BA_FFT", BANewTT, {{"Sort Order",{{"ID","Ascending"}}}})

		//Update the network
		Opts2.Global.[Fields Indices] = "FF_Time"
		Opts2.Global.Options.[Link Fields] = {{link_layer_info[11] + "." + "NC_AB_FFT", link_layer_info[11] + "." + "NC_BA_FFT"}}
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
		Opts.Global.[VDF DLL] = link_path[1] + link_path[2] + "\bpr.vdf" // remove one \
		Opts.Global.[VDF Defaults] = {, , 0.15, 4, 0}
		Opts.Output.[Flow Table] = sub_outpath + "\\MMA_LinkFlowFY" + I2S(p) + ".bin"
		Opts.Output.[Iteration Log] = sub_outpath + "\\MMA_IterationLogFY" + I2S(p) + ".bin"

		Ret = null
		ret_value_mma_fy = RunMacro("TCB Run Procedure", "MMA", Opts, &Ret)

		//Check whether the assignment succeeded and returned a Total VHT value
		//(nested checks so a missing Ret structure is logged rather than crashing the macro)
		SYSTIME = null
		ret_has_vht = 0
		if ret_value_mma_fy <> 0 then do
			if Ret <> null then do
				if Ret.length >= 2 then do
					if Ret[2] <> null then SYSTIME = Ret[2].[Total VHT]
					end
				end
			end
		if SYSTIME <> null then ret_has_vht = 1

		if SYSTIME <> null then do

			//Calculate network cost (c) for this simulation
			c[p] = SYSTIME - systime_full
			nValidSims = nValidSims + 1

			//Determine if this simulation involves link q being disrupted and, if it does, add the c for this simulation to network cost for link a, c_a
			//Also count this as a valid failed simulation for link q so the C_a denominator only reflects usable simulations
			for q = 1 to vLFP[2].length do
				if aDisrupt[q][p] > 0 then do
					c_a[q] = c_a[q] + c[p]
					nValidFail[q] = nValidFail[q] + 1
					end
				end

			sim_status = "OK"
			end

		else do
			//The assignment failed or returned no VHT. Leave c[p] null and do NOT add it into c_a -
			//a single null added into c_a would make the final NCI null for every link disrupted in this simulation.
			//Distinguish an assignment error (return value 0) from an assignment that ran but returned no Total VHT.
			if ret_value_mma_fy = 0 then sim_status = "FAILED (MMA error) - excluded from NCI"
			else sim_status = "FAILED (MMA ran but no Total VHT returned) - excluded from NCI"
			end


		//No restore is needed here: the original fields were never changed, and the next simulation rewrites the scratch
		//fields and network values for every subarea link from the in-memory originals (vOrig).

		//Write this simulation's result to the run log (open in append mode and close so the line is flushed to disk)
		if SYSTIME <> null then vht_str = Format(SYSTIME, "*0.00") else vht_str = "NULL"
		if c[p] <> null then dvht_str = Format(c[p], "*0.00") else dvht_str = "NULL"
		log_file = OpenFile(log_name, "a")
		WriteLine(log_file, I2S(p) + ", " + GetDateAndTime() + ", " + I2S(ret_value_mma_fy) + ", " + vht_str + ", " + dvht_str + ", " + sim_status)
		CloseFile(log_file)

		//Write this simulation's diagnostics
		if d_maxmult <> null then mult_str = Format(d_maxmult, "*0.00") else mult_str = "NULL"
		if d_mincap <> null then cap_str = Format(d_mincap, "*0.0000") else cap_str = "NULL"
		drow = I2S(p) + "," + RunMacro("NC Fmt", ret_value_mma_fy) + "," + RunMacro("NC Fmt", ret_value_un1) + "," + RunMacro("NC Fmt", ret_value_un2)
		drow = drow + "," + sim_status + "," + vht_str + "," + dvht_str
		drow = drow + "," + I2S(d_n) + "," + Format(d_maxdm, "*0.0000") + "," + cap_str + "," + mult_str
		drow = drow + "," + Trim(d_ids_dm) + "," + Trim(d_ids_mult)
		diag_file = OpenFile(diag_name, "a")
		WriteLine(diag_file, drow)
		CloseFile(diag_file)

		//Clean up by getting rid of the assignment output files (a failed assignment may not have written them, so check first)
		//Output files from FAILED simulations are kept so the iteration log can be inspected (e.g., divergence or 500 iterations reached)
		if SYSTIME <> null then do
			if GetFileInfo(sub_outpath + "\\MMA_LinkFlowFY" + I2S(p) + ".bin") <> null then DeleteFile(sub_outpath + "\\MMA_LinkFlowFY" + I2S(p) + ".bin")
			if GetFileInfo(sub_outpath + "\\MMA_LinkFlowFY" + I2S(p) + ".dcb") <> null then DeleteFile(sub_outpath + "\\MMA_LinkFlowFY" + I2S(p) + ".dcb")
			if GetFileInfo(sub_outpath + "\\MMA_IterationLogFY" + I2S(p) + ".bin") <> null then DeleteFile(sub_outpath + "\\MMA_IterationLogFY" + I2S(p) + ".bin")
			if GetFileInfo(sub_outpath + "\\MMA_IterationLogFY" + I2S(p) + ".dcb") <> null then DeleteFile(sub_outpath + "\\MMA_IterationLogFY" + I2S(p) + ".dcb")
			end

		//Reset the TransCAD log and report files every iteration so they do not grow without bound over long runs.
		//In diag_mode the files are kept so the error messages from failed assignments can be read afterward.
		if diag_mode <> 1 then do
			ResetLogFile()
			ResetReportFile()
			end

		//This completes the simulation loop
		end

	//Return the scratch fields and the network to the intact values so nothing downstream sees a damaged network
	SetDataVectors(dbd_name + "|LinkSet", {{"NC_AB_Cap", vOrig[1]}, {"NC_BA_Cap", vOrig[2]}, {"NC_AB_FFT", vOrig[3]}, {"NC_BA_FFT", vOrig[4]}}, Sort_Links)
	link_layer_info = GetLayerInfo("VT Region Links")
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

	//Calculate C (one value) - the average increase in VHT across all VALID (successful) simulations
	cSum = VectorStatistic(c, "Sum", )
	if nValidSims > 0 then C = cSum/nValidSims else C = 0

	//Calculate C_a (one value for each link) - the average increase in VHT for ONLY those simulations when link a was disrupted
	//Calculate NCI_a, which is the difference between C and C_a for link a
	C_a = Vector(vLFP[2].length, "Float", )
	NCI_a = Vector(vLFP[2].length, "Float", )
	
	//Calculate the NCI of each link, dividing by the number of VALID simulations in which the link was disrupted
	for s = 1 to vLFP[2].length do
		if nValidFail[s] > 0 then do
			C_a[s] = c_a[s]/nValidFail[s]
			NCI_a[s] = C_a[s] - C
			end
		//Links that didn't fail (or only failed in simulations where the assignment itself failed) will have an NCI of 0
		else do
			NCI_a[s] = 0
			end
		end
	
	//Write a completion summary to the run log
	log_file = OpenFile(log_name, "a")
	WriteLine(log_file, "Simulation loop completed: " + GetDateAndTime())
	WriteLine(log_file, "Successful simulations: " + I2S(nValidSims) + " of " + I2S(nMC))
	WriteLine(log_file, "Average VHT increase across valid simulations (C): " + Format(C, "*0.00"))
	CloseFile(log_file)

	//Write NCI's to an output table
	lri_output = CreateTable("lri_output", sub_outpath + "\\FYLRI_Output.bin", "FFB", {{"Link ID", "Integer", 10, ,"Yes"},{"LFP", "Real", 10, 3, "No"},{"RDS", "Real", 10, 3, "No"},{"NCI", "Float", 10, 1, "No"}})
	rh = AddRecords("lri_output", , , {{"Empty Records", vLFP[1].length}})
	SetDataVectors("lri_output|", {{"Link ID", vLFP[1]}, {"LFP", vProbFail},{"RDS", vDamage},{"NCI", NCI_a}}, )
	
	//Added by Caliper (skipped in diag_mode so the TransCAD error messages are kept)
	if diag_mode <> 1 then do
		ResetLogFile()
		ResetReportFile()
		end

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

//Add Real fields to a view/layer if they do not already exist (existing fields and data are kept)
Macro "NC Add Real Fields" (view, flds)
	cur = GetFields(view, "All")
	strct = GetTableStructure(view)
	//ModifyTable needs the original name appended to each existing field's structure entry
	for i = 1 to strct.length do
		strct[i] = strct[i] + {strct[i][1]}
		end
	n_new = 0
	for i = 1 to flds.length do
		if ArrayPosition(cur[1], {flds[i]}, ) = 0 then do
			strct = strct + {{flds[i], "Real", 12, 4, "False", , , , , , , null}}
			n_new = n_new + 1
			end
		end
	if n_new > 0 then ModifyTable(view, strct)
endMacro

//Format a number for the diagnostic files, writing NULL for missing values
Macro "NC Fmt" (x)
	if x = null then Return("NULL")
	Return(Format(x, "*0.0000"))
endMacro


//BPR delay multiplier t/t0 = 1 + alpha*(v/c)^beta for a damaged link carrying its baseline flow.
//Returns null when it cannot be calculated (missing values or damaged capacity <= 0, which is flagged separately).
Macro "NC BPR Mult" (flow, cap, alpha, beta)
	if flow = null or cap = null then Return(null)
	if flow <= 0 then Return(1)
	if cap <= 0 then Return(null)
	Return(1 + alpha*Exp(beta*Log(flow/cap)))
endMacro
