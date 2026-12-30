import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/api_client.dart';
import '../widgets/common.dart';

class ProjectTimelineScreen extends StatefulWidget {
  const ProjectTimelineScreen({super.key, required this.project});
  final Map<String, dynamic> project;
  @override
  State<ProjectTimelineScreen> createState() => _ProjectTimelineScreenState();
}

class _ProjectTimelineScreenState extends State<ProjectTimelineScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _tasks = [];
  List<Map<String, dynamic>> _milestones = [];
  List<Map<String, dynamic>> _dependencies = [];
  DateTime _selectedDay = DateTime.now();
  String get _projectId => widget.project['id']?.toString() ?? '';

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([
        appState.api.listTasks(),
        appState.api.listProjectMilestones(_projectId),
        appState.api.listProjectDependencies(_projectId),
      ]);
      if (!mounted) return;
      setState(() {
        _tasks = (results[0] as List<Map<String,dynamic>>)
            .where((t) => t['projectId']?.toString() == _projectId).toList();
        _milestones = results[1] as List<Map<String,dynamic>>;
        _dependencies = ((results[2] as Map<String,dynamic>)['items'] as List? ?? [])
            .whereType<Map<String,dynamic>>().toList();
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Unable to load the project timeline.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  DateTime? _date(dynamic value) => DateTime.tryParse(value?.toString() ?? '');
  String _label(DateTime? d) => d == null ? 'Not scheduled' :
      '${d.day.toString().padLeft(2,'0')}/${d.month.toString().padLeft(2,'0')}/${d.year}';

  Future<DateTime?> _pickDate(DateTime? initial) => showDatePicker(
    context: context, initialDate: initial ?? DateTime.now(),
    firstDate: DateTime(2020), lastDate: DateTime(2100));

  Future<void> _editTaskSchedule(Map<String,dynamic> task) async {
    DateTime? start = _date(task['startDate']);
    DateTime? due = _date(task['dueDate']);
    final result = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
        title: Text('Schedule: ${task['title'] ?? 'Task'}'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(contentPadding: EdgeInsets.zero, title: const Text('Planned start'),
            subtitle: Text(_label(start)), trailing: Wrap(children: [
              IconButton(icon: const Icon(Icons.calendar_month), onPressed: () async {
                final d = await _pickDate(start); if(d!=null)setDialogState(()=>start=d);
              }),
              if(start!=null) IconButton(icon: const Icon(Icons.clear), onPressed: ()=>setDialogState(()=>start=null)),
            ])),
          ListTile(contentPadding: EdgeInsets.zero, title: const Text('Due date'),
            subtitle: Text(_label(due)), trailing: IconButton(icon: const Icon(Icons.calendar_month), onPressed: () async {
              final d=await _pickDate(due); if(d!=null)setDialogState(()=>due=d);
            })),
          const Text('The start date must be on or before the due date.'),
        ]),
        actions: [
          TextButton(onPressed: ()=>Navigator.pop(dialogContext,false), child: const Text('CANCEL')),
          FilledButton(onPressed: ()=>Navigator.pop(dialogContext,true), child: const Text('SAVE')),
        ],
      )));
    if(result!=true)return;
    if(start!=null && due!=null && start!.isAfter(due!)){
      _message('Start date cannot be after the due date.'); return;
    }
    final id=int.tryParse(task['id']?.toString()??''); if(id==null)return;
    try{
      await appState.api.updateTask(id,{
        'startDate': start?.toIso8601String().split('T').first,
        'dueDate': due?.toIso8601String().split('T').first,
      });
      await _load();
    }on ApiException catch(e){_message(e.message);}
    catch(_){_message('Unable to update the task schedule.');}
  }

  Future<void> _editMilestone([Map<String,dynamic>? milestone]) async {
    final title=TextEditingController(text: milestone?['title']?.toString()??'');
    final description=TextEditingController(text: milestone?['description']?.toString()??'');
    DateTime? target=_date(milestone?['targetDate']);
    double progress=((milestone?['progress'] as num?)?.toDouble()??0).clamp(0,100).toDouble();
    final formKey=GlobalKey<FormState>();
    final result=await showDialog<bool>(context:context,builder:(dialogContext)=>
      StatefulBuilder(builder:(context,setDialogState)=>AlertDialog(
        title:Text(milestone==null?'Create milestone':'Update milestone'),
        content:SizedBox(width:420,child:SingleChildScrollView(child:Form(key:formKey,child:Column(mainAxisSize:MainAxisSize.min,children:[
          TextFormField(controller:title, maxLength:160, decoration:const InputDecoration(labelText:'Milestone title'), validator:(v)=>v==null||v.trim().isEmpty?'Enter a title':null),
          TextFormField(controller:description,maxLines:3,maxLength:1000,decoration:const InputDecoration(labelText:'Description')),
          ListTile(contentPadding:EdgeInsets.zero,title:const Text('Target date'),subtitle:Text(_label(target)),trailing:IconButton(icon:const Icon(Icons.calendar_month),onPressed:()async{final d=await _pickDate(target);if(d!=null)setDialogState(()=>target=d);})),
          if(milestone!=null)...[
            Row(children:[const Text('Progress'),const Spacer(),Text('${progress.round()}%')]),
            Slider(value:progress,min:0,max:100,divisions:20,onChanged:(v)=>setDialogState(()=>progress=v)),
          ],
        ])))),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(dialogContext,false),child:const Text('CANCEL')),
          FilledButton(onPressed:()=>Navigator.pop(dialogContext,formKey.currentState?.validate()??false),child:const Text('SAVE')),
        ],
      )));
    if(result==true){
      final body=<String,dynamic>{'title':title.text.trim(),'description':description.text.trim(),'targetDate':target?.toIso8601String().split('T').first,'progress':progress.round()};
      try{
        final id=int.tryParse(milestone?['id']?.toString()??'');
        if(id==null)await appState.api.createProjectMilestone(_projectId,body);
        else await appState.api.updateProjectMilestone(_projectId,id,body);
        await _load();
      }on ApiException catch(e){_message(e.message);}
      catch(_){_message('Unable to save the milestone.');}
    }
    title.dispose();description.dispose();
  }

  Future<void> _deleteMilestone(Map<String,dynamic> milestone) async {
    final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Delete milestone?'),content:Text('Delete "${milestone['title']}"?'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('CANCEL')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('DELETE'))]));
    if(yes!=true)return;
    try{await appState.api.deleteProjectMilestone(_projectId,int.parse(milestone['id'].toString()));await _load();}
    on ApiException catch(e){_message(e.message);}catch(_){_message('Unable to delete milestone.');}
  }

  void _message(String message){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(message)));}

  @override
  Widget build(BuildContext context) {
    final projectName=widget.project['name']?.toString()??_projectId;
    return Scaffold(
      appBar:KnrHeader(title:'Project Timeline • $projectName',showBack:true),
      body:_loading?const Center(child:CircularProgressIndicator()):
        _error!=null?Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Text(_error!),const SizedBox(height:12),FilledButton(onPressed:_load,child:const Text('RETRY'))])):
        RefreshIndicator(onRefresh:_load,child:ListView(padding:const EdgeInsets.all(16),children:[
          _summary(),
          const SizedBox(height:16),
          const Text('TASK CALENDAR',style:TextStyle(fontWeight:FontWeight.w800,letterSpacing:0.6)),
          const SizedBox(height:8),
          _calendarSection(),
          const SizedBox(height:16),
          Row(children:[const Expanded(child:Text('PROJECT GANTT VIEW',style:TextStyle(fontWeight:FontWeight.w800,letterSpacing:0.6))),Text('${_tasks.length} tasks • ${_milestones.length} milestones',style:Theme.of(context).textTheme.bodySmall)]),
          const SizedBox(height:8),
          _gantt(),
          const SizedBox(height:20),
          Row(children:[const Expanded(child:Text('PROJECT MILESTONES',style:TextStyle(fontWeight:FontWeight.w800,letterSpacing:0.6))),FilledButton.icon(onPressed:()=>_editMilestone(),icon:const Icon(Icons.add),label:const Text('ADD'))]),
          const SizedBox(height:8),
          if(_milestones.isEmpty)const Card(child:Padding(padding:EdgeInsets.all(16),child:Text('No milestones created for this project yet.'))),
          ..._milestones.map(_milestoneCard),
        ])),
    );
  }

  Widget _calendarSection(){
    final day=DateTime(_selectedDay.year,_selectedDay.month,_selectedDay.day);
    final dayTasks=_tasks.where((t){
      final start=_date(t['startDate'])??_date(t['dueDate']);
      final end=_date(t['dueDate'])??start;
      if(start==null||end==null)return false;
      return !day.isBefore(DateTime(start.year,start.month,start.day)) &&
          !day.isAfter(DateTime(end.year,end.month,end.day));
    }).toList();
    final dayMilestones=_milestones.where((m){
      final d=_date(m['targetDate']);
      return d!=null&&d.year==day.year&&d.month==day.month&&d.day==day.day;
    }).toList();
    return Card(elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12),side:const BorderSide(color:KnrColors.border)),child:Padding(padding:const EdgeInsets.all(8),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      CalendarDatePicker(
        initialDate:_selectedDay,
        firstDate:DateTime(2020),
        lastDate:DateTime(2100),
        onDateChanged:(d)=>setState(()=>_selectedDay=d),
      ),
      const Divider(),
      Padding(padding:const EdgeInsets.symmetric(horizontal:8,vertical:4),child:Text('AGENDA • ${_label(day)}',style:const TextStyle(fontWeight:FontWeight.w800))),
      if(dayTasks.isEmpty&&dayMilestones.isEmpty)
        const Padding(padding:EdgeInsets.all(12),child:Text('No scheduled tasks or milestones on this date.')),
      ...dayTasks.map((t)=>ListTile(
        dense:true,leading:Icon(t['done']==true?Icons.task_alt:Icons.assignment_outlined,color:t['done']==true?KnrColors.green:KnrColors.primary),
        title:Text(t['title']?.toString()??'Task'),
        subtitle:Text('Task • ${t['assignedTo']??'Unassigned'} • Due ${_label(_date(t['dueDate']))}'),
      )),
      ...dayMilestones.map((m)=>ListTile(
        dense:true,leading:const Icon(Icons.flag_outlined,color:KnrColors.amber),
        title:Text(m['title']?.toString()??'Milestone'),
        subtitle:Text('Milestone • ${m['status']??'OPEN'}'),
      )),
    ])));
  }

  Widget _summary(){
    final completed=_milestones.where((m)=>m['status']=='COMPLETED').length;
    final blocked=_dependencies.where((d)=>d['blocked']==true).map((d)=>d['taskId']).toSet().length;
    final overdue=_tasks.where((t){final due=_date(t['dueDate']);return due!=null&&due.isBefore(DateTime.now())&&t['done']!=true;}).length;
    return Wrap(spacing:8,runSpacing:8,children:[
      _metric('Tasks',_tasks.length.toString()),
      _metric('Milestones','${_milestones.length}'),
      _metric('Milestones done','$completed'),
      _metric('Blocked tasks','$blocked'),
      _metric('Overdue tasks','$overdue'),
    ]);
  }

  Widget _metric(String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.primary,
                  ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                  ),
            ),
          ],
        ),
      );

  Widget _milestoneCard(Map<String,dynamic> m){
    final done=m['status']=='COMPLETED';final progress=((m['progress'] as num?)?.toInt()??0);
    return Card(elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12),side:const BorderSide(color:KnrColors.border)),child:ListTile(
      leading:Icon(done?Icons.flag_circle:Icons.flag_outlined,color:done?KnrColors.green:KnrColors.primary),
      title:Text(m['title']?.toString()??'Milestone',style:const TextStyle(fontWeight:FontWeight.w700)),
      subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('${m['status']??'OPEN'} • Target: ${_label(_date(m['targetDate']))} • $progress%'),
        if((m['description']?.toString()??'').isNotEmpty)Text(m['description'].toString()),
        const SizedBox(height:6),LinearProgressIndicator(value:progress/100,minHeight:5),
      ]),
      trailing:PopupMenuButton<String>(onSelected:(v){if(v=='edit')_editMilestone(m);if(v=='delete')_deleteMilestone(m);},itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:Text('Edit')),PopupMenuItem(value:'delete',child:Text('Delete'))]),
    ));
  }

  Widget _gantt(){
    final dates=<DateTime>[
      ..._tasks.expand((t)=>[_date(t['startDate']),_date(t['dueDate'])]).whereType<DateTime>(),
      ..._milestones.map((m)=>_date(m['targetDate'])).whereType<DateTime>(),
    ];
    final today=DateTime.now();
    final earliest=dates.isEmpty?today:dates.reduce((a,b)=>a.isBefore(b)?a:b);
    final latest=dates.isEmpty?earliest.add(const Duration(days:20)):dates.reduce((a,b)=>a.isAfter(b)?a:b);
    final start=DateTime(earliest.year,earliest.month,earliest.day);
    final last=DateTime(latest.year,latest.month,latest.day);
    final days=(last.difference(start).inDays+1).clamp(14,365).toInt();
    final width=days*25.0;
    final rows=<Widget>[];
    rows.add(_timelineHeader(start,days,width));
    for(final t in _tasks){
      final s=_date(t['startDate'])??_date(t['dueDate']);
      final e=_date(t['dueDate'])??s;
      final taskId=t['id']?.toString()??'';
      final related=_dependencies.where((d)=>d['taskId']?.toString()==taskId).toList();
      final blocked=related.any((d)=>d['blocked']==true);
      final prerequisites=related.map((d)=>d['dependsOnTitle']?.toString()??'').where((v)=>v.isNotEmpty).join(', ');
      final info=[if(blocked)'BLOCKED', 'Assigned: ${t['assignedTo']??'Unassigned'}', if(prerequisites.isNotEmpty)'Depends on: $prerequisites'].join(' • ');
      rows.add(_timelineRow(t['title']?.toString()??'Task',s,e,start,days,width,
        color:t['done']==true?KnrColors.green:blocked?KnrColors.red:KnrColors.primary,
        subtitle:info,
        onEdit:()=>_editTaskSchedule(t)));
    }
    for(final m in _milestones){
      final d=_date(m['targetDate']);
      rows.add(_timelineRow('◆ ${m['title']}',d,d,start,days,width,color:KnrColors.amber,subtitle:'Milestone'));
    }
    if(_tasks.isEmpty&&_milestones.isEmpty)return const Card(child:Padding(padding:EdgeInsets.all(16),child:Text('Add tasks and milestones to see the project timeline.')));
    return Card(elevation:0,clipBehavior:Clip.antiAlias,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12),side:const BorderSide(color:KnrColors.border)),child:Column(children:rows));
  }

  Widget _timelineHeader(DateTime start,int days,double width)=>Row(children:[
    const SizedBox(width:156,child:Padding(padding:EdgeInsets.all(8),child:Text('WORK ITEM',style:TextStyle(fontSize:10,fontWeight:FontWeight.w800)))),
    Expanded(child:SingleChildScrollView(scrollDirection:Axis.horizontal,child:SizedBox(width:width,height:36,child:Row(children:List.generate(days,(i)=>SizedBox(width:25,child:Center(child:Text(i%7==0?' ${start.add(Duration(days:i)).day}/${start.add(Duration(days:i)).month}':'',style:const TextStyle(fontSize:9))))))))),
  ]);

  Widget _timelineRow(String title,DateTime? s,DateTime? e,DateTime rangeStart,int days,double width,{required Color color,String? subtitle,VoidCallback? onEdit}){
    final int? offset=s==null?null:s.difference(rangeStart).inDays.clamp(0,days-1).toInt();
    final int duration=s==null?0:((e??s).difference(s).inDays+1).clamp(1,days-(offset??0)).toInt();
    return Container(height:48,decoration:const BoxDecoration(border:Border(top:BorderSide(color:KnrColors.border))),child:Row(children:[
      SizedBox(width:156,child:Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:Row(children:[
        Expanded(child:Column(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:11,fontWeight:FontWeight.w600)),if(subtitle!=null)Text(subtitle,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:9,color:Colors.grey))])),
        if(onEdit!=null)IconButton(visualDensity:VisualDensity.compact,padding:EdgeInsets.zero,constraints:const BoxConstraints.tightFor(width:28,height:28),tooltip:'Edit task dates',icon:const Icon(Icons.edit_calendar_outlined,size:16),onPressed:onEdit),
      ]))),
      Expanded(child:SingleChildScrollView(scrollDirection:Axis.horizontal,child:SizedBox(width:width,height:48,child:Stack(children:[
        Row(children:List.generate(days,(_)=>Container(width:25,height:48,decoration:const BoxDecoration(border:Border(right:BorderSide(color:KnrColors.border)))))),
        if(offset!=null)Positioned(left:offset*25.0,top:15,width:duration*25.0,height:18,child:Container(decoration:BoxDecoration(color:color,borderRadius:BorderRadius.circular(5)))),
      ])))),
    ]));
  }
}
