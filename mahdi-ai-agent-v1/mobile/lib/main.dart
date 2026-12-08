import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'config.dart';

void main() => runApp(const MahdiApp());

class MahdiApp extends StatelessWidget {
  const MahdiApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Mahdi AI Agent',
    themeMode: ThemeMode.system,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff7657e8), brightness: Brightness.light), useMaterial3: true, fontFamily: 'Roboto'),
    darkTheme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff9b80ff), brightness: Brightness.dark), useMaterial3: true),
    home: const Gate(),
  );
}

class Gate extends StatefulWidget { const Gate({super.key}); @override State<Gate> createState()=>_GateState(); }
class _GateState extends State<Gate> {
  String? token;
  @override void initState(){super.initState();_load();}
  Future<void> _load() async {final p=await SharedPreferences.getInstance();setState(()=>token=p.getString('token'));}
  @override Widget build(BuildContext context)=>token==null?LoginPage(onLogin:(t)async{final p=await SharedPreferences.getInstance();await p.setString('token',t);setState(()=>token=t);}):ChatPage(token:token!,onLogout:()async{final p=await SharedPreferences.getInstance();await p.remove('token');setState(()=>token=null);});
}

class LoginPage extends StatefulWidget {final Future<void> Function(String) onLogin;const LoginPage({super.key,required this.onLogin});@override State<LoginPage> createState()=>_LoginPageState();}
class _LoginPageState extends State<LoginPage>{
 final email=TextEditingController(),password=TextEditingController();bool register=false,busy=false;String error='';
 Future<void> submit() async {setState((){busy=true;error='';});try{final r=await http.post(Uri.parse('${AppConfig.apiBaseUrl}/api/auth/${register?'register':'login'}'),headers:{'Content-Type':'application/json'},body:jsonEncode({'email':email.text.trim(),'password':password.text,'display_name':'کاربر موبایل'}));final d=jsonDecode(r.body);if(r.statusCode>=300)throw Exception(d['detail']??'خطا در ورود');await widget.onLogin(d['access_token']);}catch(e){setState(()=>error=e.toString());}finally{if(mounted)setState(()=>busy=false);}}
 @override Widget build(BuildContext context)=>Scaffold(body:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:420),child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.auto_awesome,size:48,color:Color(0xff9b80ff)),const SizedBox(height:16),const Text('MAHDI AI AGENT',style:TextStyle(fontWeight:FontWeight.bold,letterSpacing:2)),const SizedBox(height:8),Text(register?'ساخت حساب کاربری':'به فضای هوشمندت خوش آمدی',style:Theme.of(context).textTheme.headlineSmall),const SizedBox(height:24),TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'ایمیل',border:OutlineInputBorder())),const SizedBox(height:12),TextField(controller:password,obscureText:true,decoration:const InputDecoration(labelText:'رمز عبور (حداقل ۱۰ نویسه)',border:OutlineInputBorder())),if(error.isNotEmpty)Padding(padding:const EdgeInsets.all(8),child:Text(error,style:const TextStyle(color:Colors.red))),const SizedBox(height:12),FilledButton(onPressed:busy?null:submit,child:Text(busy?'لطفاً صبر کن':register?'ثبت‌نام':'ورود')),TextButton(onPressed:()=>setState(()=>register=!register),child:Text(register?'ورود به حساب':'ساخت حساب جدید') )])))));
}

class ChatPage extends StatefulWidget {final String token;final VoidCallback onLogout;const ChatPage({super.key,required this.token,required this.onLogout});@override State<ChatPage> createState()=>_ChatPageState();}
class _ChatPageState extends State<ChatPage>{
 final input=TextEditingController();final list=<Map<String,String>>[];int? conversation;bool busy=false;
 Map<String,String> get headers=>{'Content-Type':'application/json','Authorization':'Bearer ${widget.token}'};
 Future<void> send() async {final text=input.text.trim();if(text.isEmpty||busy)return;setState(()=>busy=true);input.clear();setState(()=>list.add({'role':'user','content':text}));try{if(conversation==null){final c=await http.post(Uri.parse('${AppConfig.apiBaseUrl}/api/conversations'),headers:headers,body:jsonEncode({'title':text.substring(0,text.length>50?50:text.length)}));conversation=jsonDecode(c.body)['id'];}final r=await http.post(Uri.parse('${AppConfig.apiBaseUrl}/api/conversations/$conversation/messages'),headers:headers,body:jsonEncode({'content':text}));final d=jsonDecode(r.body);if(r.statusCode>=300)throw Exception(d['detail']??'خطا');setState(()=>list.add({'role':'assistant','content':d['assistant_message']['content']}));}catch(e){setState(()=>list.add({'role':'assistant','content':'خطا: $e'}));}finally{setState(()=>busy=false);}}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Mahdi AI Agent'),actions:[IconButton(onPressed:widget.onLogout,icon:const Icon(Icons.logout))]),body:Column(children:[Expanded(child:list.isEmpty?const Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.auto_awesome,size:48),SizedBox(height:12),Text('سلام! چه کاری برات انجام بدم؟')])):ListView.builder(padding:const EdgeInsets.all(16),itemCount:list.length,itemBuilder:(c,i)=>Align(alignment:list[i]['role']=='user'?Alignment.centerRight:Alignment.centerLeft,child:Container(margin:const EdgeInsets.symmetric(vertical:6),padding:const EdgeInsets.all(12),constraints:const BoxConstraints(maxWidth:340),decoration:BoxDecoration(color:list[i]['role']=='user'?Theme.of(context).colorScheme.primaryContainer:Theme.of(context).colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(14)),child:Text(list[i]['content']!))))),if(busy)const LinearProgressIndicator(),SafeArea(child:Padding(padding:const EdgeInsets.all(12),child:Row(children:[Expanded(child:TextField(controller:input,minLines:1,maxLines:4,onSubmitted:(_)=>send(),decoration:const InputDecoration(hintText:'پیامت را بنویس...',border:OutlineInputBorder()))),const SizedBox(width:8),IconButton.filled(onPressed:busy?null:send,icon:const Icon(Icons.arrow_upward))])))]));
}
