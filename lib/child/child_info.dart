import 'dart:math';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class InformationOfDayPage extends StatefulWidget {
  final String childId;

  const InformationOfDayPage({
    super.key,
    required this.childId,
  });

  @override
  State<InformationOfDayPage> createState() =>
      _InformationOfDayPageState();
}

class _InformationOfDayPageState
    extends State<InformationOfDayPage> {
  final supabase = Supabase.instance.client;

  String? childImage;
  String? informationImage;
  String? informationText;

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchInformationOfDay();
  }

  Future<void> fetchInformationOfDay() async {
    try {
      // =========================
      // FETCH CHILD PROFILE IMAGE
      // =========================

      final response = await supabase
          .from('child')
          .select('child_pic')
          .eq(
            'child_id',
            widget.childId,
          )
          .single();

      childImage =
          response['child_pic']
              ?.toString();

      // =========================
      // FETCH ALL INFORMATION
      // =========================

      final informationResponse =
          await supabase
              .from('information')
              .select();

      // =========================
      // DAILY RANDOM LOGIC
      // =========================

      final today = DateTime.now();

      final seed =
          today.year +
          today.month +
          today.day;

      final random = Random(seed);

      final randomIndex = random.nextInt(
        informationResponse.length,
      );

      final todayInformation =
          informationResponse[randomIndex];

      informationImage =
          todayInformation['information_image']
              ?.toString();

      print(informationImage);

      informationText =
          todayInformation['information_text']
              ?.toString();

      setState(() {
        isLoading = false;
      });
    } catch (e) {
      print(
        'Error fetching information: $e',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(
        0xFFD5ECFF,
      ),

      body: SafeArea(
        child:
            isLoading
                ? const Center(
                  child:
                      CircularProgressIndicator(),
                )
                : Padding(
                  padding:
                      const EdgeInsets.all(
                        16,
                      ),

                  child: Column(
                    children: [
                      // =========================
                      // HEADER
                      // =========================

                      Row(
                        children: [
                          const Spacer(),

                          const Text(
                            'Information of the day',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight:
                                  FontWeight.bold,
                              color: Color(
                                0xFF2D2D2D,
                              ),
                            ),
                          ),

                          const Spacer(),

                          CircleAvatar(
                            radius: 22,
                            backgroundColor:
                                Colors.white,

                            backgroundImage:
                                childImage !=
                                        null
                                    ? NetworkImage(
                                      childImage!,
                                    )
                                    : null,
                          ),
                        ],
                      ),

                      const SizedBox(
                        height: 25,
                      ),

                      // =========================
                      // INFORMATION IMAGE
                      // =========================

                      Container(
                        width: 230,
                        height: 180,

                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.circular(
                                20,
                              ),
                        ),

                        clipBehavior:
                            Clip.hardEdge,

                        child:
                            informationImage !=
                                        null &&
                                    informationImage!
                                        .isNotEmpty
                                ? Image.network(
                                    informationImage!,

                                    fit:
                                        BoxFit.cover,

                                    errorBuilder:
                                        (
                                          context,
                                          error,
                                          stackTrace,
                                        ) {
                                          return const Center(
                                            child: Icon(
                                              Icons
                                                  .broken_image,
                                              size: 40,
                                            ),
                                          );
                                        },
                                  )
                                : const Center(
                                    child:
                                        CircularProgressIndicator(),
                                  ),
                      ),

                      const SizedBox(
                        height: 25,
                      ),

                      // =========================
                      // WHITE INFORMATION BOX
                      // =========================

                      Container(
                        width:
                            double.infinity,

                        padding:
                            const EdgeInsets.symmetric(
                              horizontal:
                                  20,
                              vertical: 25,
                            ),

                        decoration: BoxDecoration(
                          color:
                              Colors.white,

                          borderRadius:
                              BorderRadius.circular(
                                25,
                              ),
                        ),

                        child: Column(
                          children: [
                            const Text(
                              'Did you know?',
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight:
                                    FontWeight
                                        .bold,
                                color: Color(
                                  0xFF2D2D2D,
                                ),
                              ),
                            ),

                            const SizedBox(
                              height: 15,
                            ),

                            Text(
                              informationText ??
                                  '',

                              textAlign:
                                  TextAlign
                                      .center,

                              style:
                                  const TextStyle(
                                    fontSize:
                                        17,
                                    height:
                                        1.5,
                                    fontWeight:
                                        FontWeight
                                            .w500,
                                    color: Color(
                                      0xFF444444,
                                    ),
                                  ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(
                        height: 30,
                      ),

                      // =========================
                      // GOT IT BUTTON
                      // =========================

                      SizedBox(
                        width: 220,
                        height: 60,

                        child:
                            ElevatedButton(
                              onPressed: () {
                                Navigator.pop(
                                  context,
                                );
                              },

                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    const Color(
                                      0xFFFFE15A,
                                    ),

                                elevation: 0,

                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(
                                        16,
                                      ),
                                ),
                              ),

                              child: const Text(
                                'Got it!',
                                style: TextStyle(
                                  fontSize:
                                      24,
                                  fontWeight:
                                      FontWeight
                                          .bold,
                                  color: Color(
                                    0xFF2D2D2D,
                                  ),
                                ),
                              ),
                            ),
                      ),
                    ],
                  ),
                ),
      ),
    );
  }
}